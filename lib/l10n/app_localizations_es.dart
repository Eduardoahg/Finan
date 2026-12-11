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
  String get loanAlertsTitle => 'Préstamos por vencer';

  @override
  String get loanAlertOverdue => 'Vencida';

  @override
  String get loanAlertPay => 'Pago';

  @override
  String get loanAlertCollect => 'Cobro';

  @override
  String loanAlertDueInDays(int days) {
    return 'Vence en $days días';
  }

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

  @override
  String get loanNoticeInstallmentSoonTitle => 'Cuota próxima a vencer';

  @override
  String get loanNoticeInstallmentTodayTitle => 'Una cuota vence hoy';

  @override
  String loanNoticeInstallmentBody(String loanName, String date) {
    return '$loanName, $date';
  }

  @override
  String get loanNoticeCardSoonTitle => 'Pago de tarjeta próximo';

  @override
  String loanNoticeCardBody(String cardName, String date) {
    return '$cardName, vence el $date';
  }

  @override
  String get recurringTitle => 'Recurrencias';

  @override
  String get recurringMoreSubtitle => 'Alquiler, suscripciones, nómina y cuotas';

  @override
  String get recurringNew => 'Nueva recurrencia';

  @override
  String get recurringEdit => 'Editar recurrencia';

  @override
  String get recurringMakeRecurring => 'Hacer recurrente';

  @override
  String get recurringAddAction => 'Recurrencia';

  @override
  String get recurringEmptyTitle => 'Automatiza lo que se repite';

  @override
  String get recurringEmptyMessage =>
      'Alquiler, suscripciones, nómina o cuotas: crea una recurrencia y Finan registra cada movimiento o te avisa para confirmarlo.';

  @override
  String get recurringEmptyAction => 'Crear recurrencia';

  @override
  String get recurringLoadError => 'No se pudieron cargar las recurrencias';

  @override
  String get recurringGroupExpense => 'Gastos';

  @override
  String get recurringGroupIncome => 'Ingresos';

  @override
  String get recurringGroupTransfer => 'Transferencias';

  @override
  String recurringNextDue(String date) {
    return 'Próximo: $date';
  }

  @override
  String get recurringNoNextDue => 'Sin próximos vencimientos';

  @override
  String get recurringModeAuto => 'Automática';

  @override
  String get recurringModeAsk => 'Por confirmar';

  @override
  String get recurringStatusPaused => 'Pausada';

  @override
  String get recurringStatusEnded => 'Finalizada';

  @override
  String get recurringPause => 'Pausar';

  @override
  String get recurringResume => 'Reanudar';

  @override
  String get recurringDelete => 'Borrar';

  @override
  String recurringMenuTooltip(String name) {
    return 'Opciones de $name';
  }

  @override
  String get recurringPaused => 'Recurrencia pausada';

  @override
  String get recurringResumed => 'Recurrencia reanudada';

  @override
  String get recurringDeleted => 'Recurrencia borrada';

  @override
  String get recurringSaved => 'Recurrencia guardada';

  @override
  String get recurringDeleteTitle => '¿Borrar recurrencia?';

  @override
  String recurringDeleteBody(String name) {
    return 'Se dejará de repetir \"$name\". Los movimientos que ya se registraron se conservan.';
  }

  @override
  String get recurringBackdatedTitle => 'Movimientos atrasados';

  @override
  String recurringBackdatedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se registrarán $count movimientos atrasados',
      one: 'Se registrará 1 movimiento atrasado',
    );
    return '$_temp0';
  }

  @override
  String get recurringBackdatedConfirm => 'Registrar y guardar';

  @override
  String get recurringCancel => 'Cancelar';

  @override
  String get recurringNotFound => 'La recurrencia no existe';

  @override
  String get recurringTransactionNotFound => 'El movimiento no existe';

  @override
  String get recurringFormLoadError => 'No se pudo cargar el formulario';

  @override
  String get recurringFieldName => 'Nombre';

  @override
  String get recurringFieldNameHint => 'Ej. Netflix, Alquiler';

  @override
  String get recurringFieldAmount => 'Monto';

  @override
  String get recurringFieldAmountSent => 'Monto enviado';

  @override
  String get recurringFieldAmountReceived => 'Monto recibido';

  @override
  String get recurringFieldAccount => 'Cuenta';

  @override
  String get recurringSelectAccount => 'Selecciona una cuenta';

  @override
  String get recurringFieldFromAccount => 'Desde la cuenta';

  @override
  String get recurringFieldToAccount => 'Hacia la cuenta';

  @override
  String get recurringFieldCategory => 'Categoría';

  @override
  String get recurringNoCategory => 'Sin categoría';

  @override
  String get recurringFieldDescription => 'Descripción (opcional)';

  @override
  String get recurringKindExpense => 'Gasto';

  @override
  String get recurringKindIncome => 'Ingreso';

  @override
  String get recurringKindTransfer => 'Transferencia';

  @override
  String get recurringSectionSchedule => 'Frecuencia';

  @override
  String get recurringFrequencyDaily => 'Diaria';

  @override
  String get recurringFrequencyWeekly => 'Semanal';

  @override
  String get recurringFrequencyMonthly => 'Mensual';

  @override
  String get recurringFrequencyYearly => 'Anual';

  @override
  String get recurringFieldFrequency => 'Se repite';

  @override
  String get recurringFieldInterval => 'Repetir cada';

  @override
  String get recurringUnitDays => 'días';

  @override
  String get recurringUnitWeeks => 'semanas';

  @override
  String get recurringUnitMonths => 'meses';

  @override
  String get recurringUnitYears => 'años';

  @override
  String get recurringFieldMonthDay => 'Día del mes';

  @override
  String get recurringMonthDayHelper => 'Vacío: el día de la fecha de inicio';

  @override
  String get recurringLastDay => 'Último día del mes';

  @override
  String get recurringFieldStart => 'Inicio';

  @override
  String get recurringStartFromTransaction => 'El movimiento original cuenta como la primera vez';

  @override
  String get recurringFieldEnd => 'Termina';

  @override
  String get recurringEndNever => 'Nunca';

  @override
  String get recurringEndOnDate => 'En una fecha';

  @override
  String get recurringEndAfterCount => 'Después de N veces';

  @override
  String get recurringFieldEndDate => 'Fecha final';

  @override
  String get recurringFieldEndCount => 'Número de veces';

  @override
  String get recurringSectionMode => 'Al llegar la fecha';

  @override
  String get recurringModeAutoOption => 'Registrar automáticamente';

  @override
  String get recurringModeAskOption => 'Pedirme confirmación';

  @override
  String get recurringTransferNote => 'Las transferencias no cuentan como ingreso ni gasto.';

  @override
  String get recurringInvalidNumber => 'Indica un número entero';

  @override
  String get recurringSave => 'Guardar';

  @override
  String get recurringSaveChanges => 'Guardar cambios';

  @override
  String get scheduleEveryDay => 'cada día';

  @override
  String scheduleEveryNDays(int n) {
    return 'cada $n días';
  }

  @override
  String get scheduleEveryWeek => 'cada semana';

  @override
  String scheduleEveryNWeeks(int n) {
    return 'cada $n semanas';
  }

  @override
  String scheduleEveryMonthDay(String day) {
    return 'cada mes, día $day';
  }

  @override
  String scheduleEveryNMonthsDay(String day, int n) {
    return 'cada $n meses, día $day';
  }

  @override
  String get scheduleEveryMonthLast => 'cada mes, último día';

  @override
  String scheduleEveryNMonthsLast(int n) {
    return 'cada $n meses, último día';
  }

  @override
  String scheduleEveryYearOn(String date) {
    return 'cada año, el $date';
  }

  @override
  String scheduleEveryNYearsOn(String date, int n) {
    return 'cada $n años, el $date';
  }

  @override
  String scheduleEveryYearLast(String month) {
    return 'cada año, último día de $month';
  }

  @override
  String scheduleEveryNYearsLast(String month, int n) {
    return 'cada $n años, último día de $month';
  }

  @override
  String get upcomingTitle => 'Próximos';

  @override
  String get upcomingLoadError => 'No se pudieron cargar los próximos movimientos';

  @override
  String get upcomingPendingTitle => 'Por confirmar';

  @override
  String get upcomingActionPost => 'Registrar';

  @override
  String get upcomingActionEdit => 'Editar';

  @override
  String get upcomingActionSkip => 'Saltar';

  @override
  String get upcomingResolvePreviousFirst => 'Primero resuelve la ocurrencia anterior';

  @override
  String upcomingNoticeSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te avisamos $count veces, no lo dejes pasar',
      one: 'Te avisamos 1 vez, no lo dejes pasar',
    );
    return '$_temp0';
  }

  @override
  String get upcomingPosted => 'Movimiento registrado';

  @override
  String get upcomingSkipped => 'Ocurrencia omitida';

  @override
  String upcomingPriceUp(String percent) {
    return 'subió $percent %';
  }

  @override
  String upcomingPriceDown(String percent) {
    return 'bajó $percent %';
  }

  @override
  String upcomingPriceChanged(String name, String change) {
    return 'El monto de $name $change';
  }

  @override
  String get upcomingUpdateRuleAmount => 'Actualizar monto de la regla';

  @override
  String get upcomingRuleUpdated => 'Monto de la regla actualizado';

  @override
  String get upcomingChartProjection => 'Saldo';

  @override
  String get upcomingChartCalendar => 'Calendario';

  @override
  String get upcomingChartByCategory => 'Categorías';

  @override
  String get upcomingChartAccount => 'Cuenta';

  @override
  String upcomingNegativeOn(String date) {
    return 'Quedaría en negativo el $date';
  }

  @override
  String get upcomingNoNegative => 'Sin saldo negativo en los próximos 90 días';

  @override
  String get upcomingNoAccounts => 'Crea una cuenta para ver la proyección';

  @override
  String get upcomingHeatLess => 'Menos';

  @override
  String get upcomingHeatMore => 'Más';

  @override
  String upcomingHeatCell(String date, String amount) {
    return '$date: $amount';
  }

  @override
  String get upcomingHeatNone => 'sin salidas';

  @override
  String get upcomingHeatSemantics => 'Salidas por día de las próximas 13 semanas';

  @override
  String get upcomingRange30 => '30 días';

  @override
  String get upcomingRange90 => '90 días';

  @override
  String get upcomingCategoriesEmpty => 'No hay salidas previstas en este periodo';

  @override
  String upcomingMissingRates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count salidas sin tasa no se cuentan',
      one: '1 salida sin tasa no se cuenta',
    );
    return '$_temp0';
  }

  @override
  String get upcomingListTitle => 'Próximos 90 días';

  @override
  String get upcomingListEmpty => 'No hay vencimientos en los próximos 90 días';

  @override
  String upcomingInstallmentSubtitle(String date, int seq) {
    return '$date · Cuota $seq';
  }

  @override
  String upcomingInstallmentNoRate(String date, int seq) {
    return '$date · Cuota $seq · sin tasa';
  }

  @override
  String get upcomingSubscriptionsTitle => 'Suscripciones';

  @override
  String get upcomingSubscriptionsPerYear => 'al año';

  @override
  String get upcomingSubscriptionsTotal => 'Total al año';

  @override
  String upcomingWithoutRate(int count) {
    return '$count sin tasa';
  }

  @override
  String get upcomingAutoSkippedLink => 'Omitidas automáticamente';

  @override
  String get upcomingAutoSkippedMessage =>
      'Estas ocurrencias pasaron 47 días sin confirmar y se omitieron.';

  @override
  String get upcomingAutoSkippedEmpty => 'Nada se ha omitido automáticamente';

  @override
  String get upcomingWeekTitle => 'Próximos 7 días';

  @override
  String get upcomingWeekOutflows => 'Salidas';

  @override
  String upcomingWeekPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count por confirmar',
      one: '1 por confirmar',
    );
    return '$_temp0';
  }

  @override
  String upcomingWeekNegative(String account, String date) {
    return '$account quedaría en negativo el $date';
  }

  @override
  String get notificationChannelName => 'Recordatorios';

  @override
  String get notificationChannelDescription => 'Avisos de recurrencias por confirmar';

  @override
  String get transactionLoanTitle => 'Movimiento de préstamo';

  @override
  String get transactionLoanOwned =>
      'Este movimiento pertenece a un préstamo. Se modifica desde el préstamo.';

  @override
  String get loansTitle => 'Préstamos';

  @override
  String get loansMoreSubtitle => 'Lo que debes y lo que te deben';

  @override
  String get loansTabPayable => 'Debo';

  @override
  String get loansTabReceivable => 'Me deben';

  @override
  String get loansAdd => 'Nuevo préstamo';

  @override
  String get loansEmptyPayableTitle => 'No tienes deudas registradas';

  @override
  String get loansEmptyReceivableTitle => 'Nadie te debe por ahora';

  @override
  String get loansEmptyMessage => 'Registra un préstamo para seguir sus cuotas y su saldo.';

  @override
  String get loansLoadError => 'No se pudieron cargar los préstamos';

  @override
  String get loansSelectOne => 'Selecciona un préstamo para ver su detalle';

  @override
  String get loanNotFound => 'No se encontró el préstamo';

  @override
  String get loanRemaining => 'Saldo pendiente';

  @override
  String loanPercentPaid(int percent) {
    return '$percent % pagado';
  }

  @override
  String loanNextInstallment(String date) {
    return 'Próxima cuota $date';
  }

  @override
  String get loanNoNextInstallment => 'Sin cuotas pendientes';

  @override
  String get loanOpenEnded => 'Sin plazo';

  @override
  String get loanStatusPaid => 'Pagado';

  @override
  String get loanStatusWrittenOff => 'Dado por perdido';

  @override
  String loanCounterparty(String name) {
    return 'Con $name';
  }

  @override
  String get loanSummaryPrincipal => 'Capital';

  @override
  String get loanSummaryRate => 'Tasa anual';

  @override
  String get loanSummaryMethod => 'Método';

  @override
  String get loanSummaryTerm => 'Plazo';

  @override
  String loanSummaryTermCount(int count) {
    return '$count cuotas';
  }

  @override
  String get loanMethodNone => 'Sin interés';

  @override
  String get loanMethodFlat => 'Interés plano';

  @override
  String get loanMethodFrench => 'Cuota fija (francés)';

  @override
  String get loanFrequencyWeekly => 'Semanal';

  @override
  String get loanFrequencyBiweekly => 'Quincenal';

  @override
  String get loanFrequencyMonthly => 'Mensual';

  @override
  String get loanFrequencyCustom => 'Cada N días';

  @override
  String get loanScheduleTitle => 'Calendario de cuotas';

  @override
  String loanInstallmentLabel(int seq, String date) {
    return 'Cuota $seq · $date';
  }

  @override
  String get loanInstallmentDue => 'Pendiente';

  @override
  String get loanInstallmentPartial => 'Parcial';

  @override
  String get loanInstallmentPaid => 'Pagada';

  @override
  String get loanInstallmentSkipped => 'Omitida';

  @override
  String get loanInstallmentOverdue => 'Vencida';

  @override
  String get loanPaymentsTitle => 'Historial de pagos';

  @override
  String get loanPaymentsEmpty => 'Aún no hay pagos';

  @override
  String get loanPaymentInstallment => 'Cuota';

  @override
  String get loanPaymentExtra => 'Abono extra';

  @override
  String get loanPaymentDisbursement => 'Desembolso';

  @override
  String get loanPaymentWriteOff => 'Dado por perdido';

  @override
  String get loanActionPay => 'Registrar pago';

  @override
  String get loanActionExtra => 'Abono extra';

  @override
  String get loanActionRepay => 'Registrar abono';

  @override
  String get loanActionWriteOff => 'Dar por perdido';

  @override
  String get loanActionUndo => 'Deshacer último pago';

  @override
  String get loanDialogCancel => 'Cancelar';

  @override
  String get loanWriteOffTitle => '¿Dar por perdido este préstamo?';

  @override
  String loanWriteOffBody(String name) {
    return 'El saldo pendiente de \"$name\" se ajustará a cero. No cuenta como gasto.';
  }

  @override
  String get loanWrittenOff => 'Préstamo dado por perdido';

  @override
  String get loanUndoTitle => '¿Deshacer el último pago?';

  @override
  String get loanUndoBody =>
      'Se borrará el último pago registrado (aunque tenga una fecha anterior) con sus movimientos y la cuota volverá a su estado anterior.';

  @override
  String get loanUndoConfirm => 'Deshacer';

  @override
  String loanUndoTarget(String date) {
    return 'Pago del $date';
  }

  @override
  String get loanUndone => 'Pago deshecho';

  @override
  String get loanPayTitle => 'Pagar cuota';

  @override
  String loanPayInstallment(int seq, String date) {
    return 'Cuota $seq · vence $date';
  }

  @override
  String get loanPayAmount => 'Monto';

  @override
  String get loanPaySplit => 'Reparto';

  @override
  String get loanPayFee => 'Cargo';

  @override
  String get loanPayInterest => 'Interés';

  @override
  String get loanPayPrincipal => 'Capital';

  @override
  String get loanPayPartial => 'La cuota quedará parcial. Faltará:';

  @override
  String get loanPayExcess => 'El excedente se ofrecerá como abono extra:';

  @override
  String get loanPayExcessCapped =>
      'El excedente supera el capital pendiente; solo se ofrecerá como abono:';

  @override
  String get loanPayPartTooHigh => 'Supera lo que falta de esta parte';

  @override
  String get loanPaySplitMismatch => 'El reparto debe sumar el monto (o lo que falta de la cuota)';

  @override
  String loanPayAccountAmount(String account) {
    return 'Monto en $account';
  }

  @override
  String get loanPayAccountAmountHint => 'Lo que salió o entró en la cuenta, en su moneda';

  @override
  String get loanPayAccountAmountRequired => 'Indica cuánto salió o entró en la cuenta';

  @override
  String get loanPayAccountAmountInvalid =>
      'Revisa el monto en la cuenta: no corresponde a una tasa razonable';

  @override
  String loanPayRate(String from, String to) {
    return 'Tasa $from → $to';
  }

  @override
  String loanPayRateHint(String from, String to) {
    return '1 $from = ? $to. Se guarda con el movimiento y no cambia después.';
  }

  @override
  String get loanPayRateInvalid => 'Indica una tasa válida';

  @override
  String get loanPayMissingRate => 'No hay una tasa guardada para esa fecha';

  @override
  String get loanPayDate => 'Fecha del pago';

  @override
  String get loanPayDateBeforeStart => 'La fecha no puede ser anterior al inicio del préstamo';

  @override
  String get loanPayAmountRejected => 'El monto debe ser mayor que cero y no superar lo pendiente';

  @override
  String get loanPayNoAccount => 'Elige la cuenta de pago del préstamo para registrar pagos';

  @override
  String get loanPayNothingDue => 'No hay cuotas pendientes';

  @override
  String get loanPayFailed => 'No se pudo registrar el pago';

  @override
  String get loanPaySave => 'Guardar pago';

  @override
  String get loanPaySaved => 'Pago registrado';

  @override
  String get loanExtraTitle => 'Abono extra a capital';

  @override
  String get loanExtraAmount => 'Monto a capital';

  @override
  String get loanExtraReduceTerm => 'Reducir plazo';

  @override
  String get loanExtraReduceTermHint => 'Misma cuota, terminas antes';

  @override
  String get loanExtraLowerInstallment => 'Bajar cuota';

  @override
  String get loanExtraLowerInstallmentHint => 'Mismo plazo, cuotas menores';

  @override
  String get loanExtraSaving => 'Ahorro de interés:';

  @override
  String get loanExtraOverRemaining => 'Supera el capital pendiente; se registrará como máximo:';

  @override
  String get loanExtraNotRecorded => 'El excedente no se registró como abono extra';

  @override
  String get loanExtraSave => 'Guardar abono';

  @override
  String get loanExtraSaved => 'Abono registrado';

  @override
  String get loanRepayTitle => 'Abono a un préstamo sin plazo';

  @override
  String get loanRepayPrincipal => 'Capital';

  @override
  String get loanRepayInterest => 'Interés (opcional)';

  @override
  String get loanEdit => 'Editar préstamo';

  @override
  String get loanDelete => 'Eliminar préstamo';

  @override
  String get loanDeleteTitle => 'Eliminar préstamo';

  @override
  String loanDeleteBody(String name) {
    return 'Se eliminará \"$name\" con sus cuotas, pagos y movimientos. Esta acción no se puede deshacer.';
  }

  @override
  String get loanDeleteCancel => 'Cancelar';

  @override
  String get loanDeleteConfirm => 'Eliminar';

  @override
  String get loanDeleted => 'Préstamo eliminado';

  @override
  String get loanSaved => 'Préstamo guardado';

  @override
  String get loanFormNew => 'Nuevo préstamo';

  @override
  String get loanFormEdit => 'Editar préstamo';

  @override
  String get loanFormSave => 'Guardar préstamo';

  @override
  String get loanFormSaveChanges => 'Guardar cambios';

  @override
  String get loanFormLoadError => 'No se pudo cargar el formulario';

  @override
  String get loanFormDirection => 'Tipo';

  @override
  String get loanFormPayable => 'Debo';

  @override
  String get loanFormReceivable => 'Me deben';

  @override
  String get loanFormName => 'Nombre';

  @override
  String get loanFormNameHint => 'Ej.: Préstamo de la moto';

  @override
  String get loanFormCounterparty => 'Persona o entidad (opcional)';

  @override
  String get loanFormCurrency => 'Moneda';

  @override
  String get loanFormPrincipal => 'Capital';

  @override
  String get loanFormRate => 'Tasa anual (%)';

  @override
  String get loanFormInvalidRate => 'Tasa no válida';

  @override
  String get loanFormOpenEnded => 'Sin plazo';

  @override
  String get loanFormOpenEndedHint => 'Sin cuotas fijas; registras abonos cuando quieras';

  @override
  String get loanFormMethod => 'Método de interés';

  @override
  String get loanFormTerm => 'Número de cuotas';

  @override
  String get loanFormInvalidTerm => 'Número no válido';

  @override
  String get loanFormFrequency => 'Frecuencia';

  @override
  String get loanFormIntervalDays => 'Días entre cuotas';

  @override
  String get loanFormStartOn => 'Fecha de inicio';

  @override
  String get loanFormFirstDueOn => 'Primera cuota';

  @override
  String get loanFormPaymentAccount => 'Cuenta de pago';

  @override
  String get loanFormNoAccount => 'Sin cuenta';

  @override
  String get loanFormDisbursement => 'Registrar el desembolso en la cuenta';

  @override
  String get loanFormDisbursementAmount => 'Monto en la moneda de la cuenta';

  @override
  String get loanFormAlreadyPaid => 'Cuotas ya pagadas';

  @override
  String get loanFormAlreadyPaidHint => 'Si el préstamo ya estaba en marcha';

  @override
  String get loanFormNotes => 'Notas (opcional)';

  @override
  String get loanFormLocked =>
      'Con pagos registrados solo puedes cambiar nombre, contraparte, cuenta de pago y notas.';

  @override
  String get loanPreviewTitle => 'Vista previa del calendario';

  @override
  String get loanPreviewEmpty => 'Completa capital, tasa y plazo para ver las cuotas';

  @override
  String loanPreviewRow(int seq, String date) {
    return 'Cuota $seq · $date';
  }

  @override
  String get loanPreviewTotalInterest => 'Interés total';

  @override
  String loanPreviewMore(int count) {
    return 'y $count cuotas más';
  }

  @override
  String get backupPreviewTitle => '¿Importar este respaldo?';

  @override
  String get backupPreviewRestore =>
      'Este dispositivo no tiene datos: se restaurará el respaldo tal cual.';

  @override
  String get backupPreviewMerge =>
      'Se combinará con tus datos. Si un registro existe en ambos lados, se conserva la versión editada más recientemente.';

  @override
  String backupPreviewCounts(int inserted, int updated, int skipped) {
    return '$inserted nuevos · $updated act. · $skipped sin cambios';
  }

  @override
  String backupImportLoansReplaced(int loans, int payments, int transactions) {
    String _temp0 = intl.Intl.pluralLogic(
      loans,
      locale: localeName,
      other: '$loans préstamos',
      one: '1 préstamo',
    );
    return 'El respaldo tiene una versión más reciente de $_temp0: se reemplazarán sus pagos ($payments) y movimientos ($transactions) de este dispositivo por los del respaldo.';
  }

  @override
  String get backupPreviewCancel => 'Cancelar';

  @override
  String get backupPreviewConfirm => 'Importar';

  @override
  String backupImported(int inserted, int updated) {
    return 'Importado: $inserted nuevos, $updated actualizados';
  }

  @override
  String backupImportedLoansReplaced(int loans, int payments, int transactions) {
    return 'préstamos reemplazados: $loans ($payments pagos, $transactions movimientos)';
  }
}
