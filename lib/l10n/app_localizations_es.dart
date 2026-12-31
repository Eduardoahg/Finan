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
  String get dashboardMonthIncome => 'Ingresos del mes';

  @override
  String get dashboardMonthExpenses => 'Gastos del mes';

  @override
  String get dashboardDueWeek => 'Por pagar en 7 días';

  @override
  String get dashboardFlow => 'Ingresos y gastos, últimos 6 meses';

  @override
  String get dashboardSearch => 'Buscar movimientos';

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
  String get loanAlertLateFee => 'Mora acumulada';

  @override
  String get loanAlertCollect => 'Cobro';

  @override
  String loanAlertDueInDays(int days) {
    return 'Vence en $days días';
  }

  @override
  String get alertsTitle => 'Alertas';

  @override
  String savingsAlertGoalBehind(String name) {
    return 'Meta atrasada · $name';
  }

  @override
  String savingsAlertGoalPastDeadline(String name) {
    return 'Meta con fecha pasada · $name';
  }

  @override
  String savingsAlertCertificateToday(String name) {
    return 'Certificado vence hoy · $name';
  }

  @override
  String savingsAlertCertificateTomorrow(String name) {
    return 'Certificado vence mañana · $name';
  }

  @override
  String savingsAlertCertificateDue(int days, String name) {
    return 'Certificado vence en $days días · $name';
  }

  @override
  String get savingsNoticeGoalBehindTitle => 'Meta atrasada';

  @override
  String savingsNoticeGoalBehindBody(String goalName) {
    return '$goalName: vas por debajo del ritmo para llegar a tiempo';
  }

  @override
  String get savingsNoticeCertificateSoonTitle => 'Certificado próximo a vencer';

  @override
  String get savingsNoticeCertificateTodayTitle => 'Un certificado vence hoy';

  @override
  String savingsNoticeCertificateBody(String accountName, String date) {
    return '$accountName, vence el $date';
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
  String get recurringDueNoticeTitle => 'Hoy toca un movimiento recurrente';

  @override
  String recurringDueNoticeAuto(String name, String date) {
    return '$name, $date. Finan lo registra al abrir la app.';
  }

  @override
  String recurringDueNoticeAsk(String name, String date) {
    return '$name, $date. Confírmalo en Finan.';
  }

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
  String get loanNoticeCardTodayTitle => 'Hoy vence el pago de tarjeta';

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
  String get recurringFieldNoticeTime => 'Hora del aviso (opcional)';

  @override
  String recurringNoticeTimeHelper(String time) {
    return 'Sin hora, el aviso sale a las $time. El movimiento se registra por fecha.';
  }

  @override
  String recurringNoticeTimeLateHelper(String time) {
    return 'Sin hora, el aviso sale a las $time. En este dispositivo puede llegar hasta una hora tarde. El movimiento se registra por fecha.';
  }

  @override
  String get recurringNoticesLateTitle => 'Los avisos pueden llegar tarde';

  @override
  String get recurringNoticesLateBody =>
      'Android puede retrasarlos hasta una hora. Si permites las alarmas exactas, llegan a la hora puesta.';

  @override
  String get recurringNoticesLateAction => 'Permitir';

  @override
  String get recurringNoticesLateDismiss => 'Ahora no';

  @override
  String get recurringNoticeTimeClear => 'Quitar la hora';

  @override
  String get recurringNoticesBlockedTitle => 'Los avisos están desactivados';

  @override
  String get recurringNoticesBlockedBody =>
      'Este dispositivo no deja que Finan te avise cuando toca un movimiento.';

  @override
  String get recurringNoticesBlockedAction => 'Abrir ajustes';

  @override
  String recurringNextDueWithNotice(String date, String time) {
    return 'Próximo: $date · aviso $time';
  }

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
  String get loanMethodInterestOnly => 'Solo rédito';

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
  String get loanPaymentClosingCost => 'Gastos de cierre';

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
  String get loanPayExcess => 'El excedente se aplicará como abono a capital:';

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
  String get loanPayOverdueFirst => 'Registra primero las cuotas vencidas';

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
  String get loanFormRatePeriod => 'Tasa por período (%)';

  @override
  String get loanFormRateEntryAnnual => 'Anual';

  @override
  String get loanFormRateEntryPeriod => 'Por período';

  @override
  String get loanFormRateNotExact => 'Esa tasa por período no equivale a una tasa anual exacta';

  @override
  String get loanFormInterestOnlyNotice =>
      'Pagas solo el rédito (el interés) en cada período y el capital al final. No lleva plazo.';

  @override
  String get loanMoreTitle => 'Más condiciones';

  @override
  String get loanClosingTitle => 'Gastos de cierre';

  @override
  String get loanClosingAmount => 'Monto de los gastos de cierre';

  @override
  String get loanClosingPercent => 'Calcular por porcentaje (%)';

  @override
  String get loanClosingMin => 'Mínimo';

  @override
  String get loanClosingMax => 'Máximo';

  @override
  String get loanClosingHint =>
      'Se descuentan del capital que recibes y se pagan desde la cuenta de pago';

  @override
  String get loanLateTitle => 'Mora';

  @override
  String get loanLateKind => 'Recargo por mora';

  @override
  String get loanLateKindNone => 'Sin recargo';

  @override
  String get loanLateKindPercent => 'Porcentaje de la cuota atrasada';

  @override
  String get loanLateKindFixed => 'Monto fijo';

  @override
  String get loanLateValuePercent => 'Recargo (%)';

  @override
  String get loanLateValueFixed => 'Recargo (monto)';

  @override
  String get loanLateGrace => 'Días de gracia';

  @override
  String get loanPrepayTitle => 'Pago anticipado';

  @override
  String get loanPrepayPercent => 'Penalidad sobre el capital abonado (%)';

  @override
  String get loanPrepayMonths => 'Aplica durante los primeros (meses)';

  @override
  String get loanPrepayMonthsHint => 'Vacío: aplica siempre';

  @override
  String get loanCollateralTitle => 'Garantía';

  @override
  String get loanCollateralKind => 'Tipo de garantía';

  @override
  String get loanCollateralNone => 'Sin garantía';

  @override
  String get loanCollateralProperty => 'Propiedad';

  @override
  String get loanCollateralVehicle => 'Vehículo';

  @override
  String get loanCollateralSavings => 'Ahorros';

  @override
  String get loanCollateralOther => 'Otra';

  @override
  String get loanCollateralNote => 'Detalle de la garantía (opcional)';

  @override
  String get loanGuaranteeAccount => 'Cuenta de ahorro';

  @override
  String get loanGuaranteeAmount => 'Monto en garantía';

  @override
  String get loanGuaranteePickAccount => 'Elige la cuenta de ahorro';

  @override
  String get loanGuaranteeAdd => 'Agregar otra cuenta';

  @override
  String get loanGuaranteeRemove => 'Quitar cuenta';

  @override
  String get loanGuaranteeNoAccounts => 'No tienes cuentas de ahorro para dar en garantía';

  @override
  String get loanInsuranceTitle => 'Seguros';

  @override
  String get loanInsuranceAdd => 'Agregar seguro';

  @override
  String get loanInsuranceRemove => 'Quitar seguro';

  @override
  String get loanInsuranceKind => 'Tipo de seguro';

  @override
  String get loanInsuranceKindLife => 'Seguro de vida';

  @override
  String get loanInsuranceKindFire => 'Seguro de incendio';

  @override
  String get loanInsuranceKindVehicle => 'Seguro de vehículo';

  @override
  String get loanInsuranceKindOther => 'Otro seguro';

  @override
  String get loanInsuranceLabel => 'Nombre (opcional)';

  @override
  String get loanInsuranceAmount => 'Monto por cuota';

  @override
  String loanInsuranceUntil(String date) {
    return 'Terminó el $date';
  }

  @override
  String get loanInsuranceFrom => 'Desde';

  @override
  String get loanPreviewInstallment => 'Cuota';

  @override
  String get loanPreviewInsurance => 'Seguro';

  @override
  String get loanPreviewReceived => 'Recibes';

  @override
  String get loanPreviewTotalToPay => 'Pagarás en total';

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

  @override
  String get savingsSection => 'Rendimiento';

  @override
  String get savingsEnable => 'Esta cuenta genera intereses';

  @override
  String get savingsEnableHint => 'La app estima lo que ganas; el interés real lo registras tú.';

  @override
  String get savingsInstitution => 'Tipo de entidad';

  @override
  String get savingsInstitutionBank => 'Banco';

  @override
  String get savingsInstitutionAssociation => 'Asociación de ahorros y préstamos';

  @override
  String get savingsInstitutionCooperative => 'Cooperativa';

  @override
  String get savingsInstitutionOther => 'Otra';

  @override
  String get savingsKind => 'Tipo de ahorro';

  @override
  String get savingsKindDemand => 'A la vista (retirable)';

  @override
  String get savingsKindContributions => 'Aportaciones';

  @override
  String get savingsKindProgrammed => 'Programado';

  @override
  String get savingsKindChristmas => 'Navideño';

  @override
  String get savingsKindCertificate => 'Certificado financiero';

  @override
  String get savingsRate => 'Tasa anual (%)';

  @override
  String get savingsRateHint => 'Ej. 6,50';

  @override
  String get savingsRateFrom => 'Vigente desde';

  @override
  String get savingsRateEditHint =>
      'Para cambiar la tasa usa «Nueva tasa desde…» en el detalle de la cuenta.';

  @override
  String get savingsCompounding => 'Capitalización';

  @override
  String get savingsCompoundingNone => 'Interés simple';

  @override
  String get savingsCompoundingMonthly => 'Mensual';

  @override
  String get savingsCompoundingQuarterly => 'Trimestral';

  @override
  String get savingsCompoundingAnnual => 'Anual';

  @override
  String get savingsCompoundingAtMaturity => 'Al vencimiento';

  @override
  String get savingsDayCount => 'Base de días';

  @override
  String savingsDayCountValue(int days) {
    return '$days días';
  }

  @override
  String get savingsWithholding => 'Retención de ISR (%)';

  @override
  String get savingsLockedUntil => 'Bloqueado hasta';

  @override
  String get savingsChristmasHint => 'Interés simple; se entrega el 15 de diciembre.';

  @override
  String get savingsContributionsHint =>
      'Las aportaciones no se pueden retirar; los excedentes anuales los registras tú.';

  @override
  String get savingsCertStartOn => 'Fecha de inicio';

  @override
  String get savingsCertTerm => 'Plazo (meses)';

  @override
  String get savingsCertAutoRenew => 'Renovación automática';

  @override
  String get savingsCertPayout => 'Destino del interés';

  @override
  String get savingsCertPayoutReinvest => 'Reinvertir';

  @override
  String get savingsCertPayoutAccount => 'Pagar a una cuenta';

  @override
  String get savingsCertPayoutAccountField => 'Cuenta de pago del interés';

  @override
  String get savingsCertPenalty => 'Penalidad por cancelar antes (%)';

  @override
  String get savingsCertPenaltyHint => 'Parte del interés ganado que se pierde';

  @override
  String get savingsErrorAccount => 'El rendimiento solo aplica a cuentas de ahorro';

  @override
  String get savingsErrorRate => 'Escribe una tasa entre 0 y 1000 %, con hasta dos decimales';

  @override
  String get savingsErrorRateFrom => 'Fecha de vigencia no válida';

  @override
  String get savingsErrorRateDuplicate => 'Ya hay una tasa desde esa fecha';

  @override
  String get savingsErrorWithholding => 'La retención debe estar entre 0 y 100 %';

  @override
  String get savingsErrorCompounding => 'Esa capitalización no aplica a este tipo de ahorro';

  @override
  String savingsErrorTerm(int max) {
    return 'El plazo debe estar entre 1 y $max meses';
  }

  @override
  String get savingsErrorPenalty => 'La penalidad debe estar entre 0 y 100 %';

  @override
  String get savingsErrorPayoutAccount => 'Elige otra cuenta para el pago del interés';

  @override
  String get savingsErrorLockedUntil => 'La fecha de bloqueo debe ser posterior a la apertura';

  @override
  String get savingsErrorDayCount => 'La base de días debe ser 360 o 365';

  @override
  String get savingsErrorStartOn => 'Fecha de inicio no válida';

  @override
  String get savingsErrorGeneric => 'Revisa los datos del rendimiento';

  @override
  String get savingsYieldTitle => 'Rendimiento';

  @override
  String get savingsAddYield => 'Configurar rendimiento';

  @override
  String get savingsCurrentRate => 'Tasa vigente';

  @override
  String savingsRatePerYear(String rate) {
    return '$rate anual';
  }

  @override
  String get savingsMonthEstimate => 'Interés estimado este mes';

  @override
  String savingsNetOfWithholding(String rate) {
    return 'Neto de retención ($rate)';
  }

  @override
  String get savingsRateHistory => 'Historial de tasas';

  @override
  String savingsRateSince(String date) {
    return 'Desde $date';
  }

  @override
  String get savingsNewRate => 'Nueva tasa desde…';

  @override
  String get savingsNewRateTitle => 'Nueva tasa';

  @override
  String get savingsNewRateHint => 'La tasa anterior queda en el historial.';

  @override
  String get savingsNewRateSave => 'Guardar tasa';

  @override
  String get savingsNewRateCancel => 'Cancelar';

  @override
  String get savingsNewRateSaved => 'Tasa agregada';

  @override
  String get savingsComparisonTitle => 'Estimado vs. real (6 meses)';

  @override
  String get savingsComparisonMonth => 'Mes';

  @override
  String get savingsComparisonEstimated => 'Estimado';

  @override
  String get savingsComparisonReal => 'Real';

  @override
  String get savingsComparisonClosingNote =>
      'Tu entidad acredita el interés solo en el mes de cierre: los demás meses el real sale en 0. El estimado se calcula mes a mes.';

  @override
  String get savingsRegisterInterest => 'Registrar interés real';

  @override
  String get savingsInterestDescription => 'Intereses';

  @override
  String get savingsCooperativeNotice =>
      'Las cooperativas no están cubiertas por el Fondo de Contingencia';

  @override
  String get savingsChristmasAccrued => 'Acumulado del ciclo navideño';

  @override
  String get savingsChristmasDeliver => 'a entregar el 15 de diciembre';

  @override
  String get savingsLockContributions => 'Aportaciones: no se pueden retirar';

  @override
  String savingsLockProgrammed(String date) {
    return 'Bloqueada hasta el $date';
  }

  @override
  String get savingsProjectionTitle => 'Proyección';

  @override
  String get savingsProjectionHint =>
      'Desde el saldo actual, con la tasa de hoy y neta de retención. Estos campos no se guardan.';

  @override
  String get savingsProjectionContribution => 'Aporte mensual (opcional)';

  @override
  String get savingsProjectionCustom => 'Otro plazo (meses)';

  @override
  String savingsProjectionCustomError(int max) {
    return 'Escribe un plazo de 1 a $max meses';
  }

  @override
  String savingsProjectionMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meses',
      one: '1 mes',
    );
    return '$_temp0';
  }

  @override
  String get savingsProjectionBalance => 'Saldo';

  @override
  String get savingsProjectionInterest => 'Interés neto';

  @override
  String get savingsProjectionOutOfRange => 'fuera de rango';

  @override
  String get certificateTitle => 'Certificado';

  @override
  String get certificatePrincipal => 'Monto del plazo';

  @override
  String get certificateMaturity => 'Vence';

  @override
  String certificateDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Faltan $count días',
      one: 'Falta 1 día',
      zero: 'Vence hoy',
    );
    return '$_temp0';
  }

  @override
  String certificateRenewed(String date) {
    return 'Renovado automáticamente: plazo desde el $date';
  }

  @override
  String get certificateMatured => 'Vencido: decide qué hacer con el dinero';

  @override
  String get certificateGross => 'Interés bruto al vencer';

  @override
  String get certificateWithholding => 'Retención';

  @override
  String get certificateNet => 'Neto al vencer';

  @override
  String get certificateCancelToday => 'Si cancelas hoy';

  @override
  String certificateCancelHint(String penalty) {
    return 'Interés ganado a hoy menos la penalidad ($penalty) y la retención';
  }

  @override
  String certificatePayTo(String account) {
    return 'a pagar en $account';
  }

  @override
  String get certificateReinvest => 'se reinvierte al vencer';

  @override
  String get savingsLockDialogTitle => '¿Sacar dinero de una cuenta bloqueada?';

  @override
  String get savingsLockContributionsBody => 'Esta cuenta es de aportaciones. ¿Registrar igual?';

  @override
  String savingsLockProgrammedBody(String date) {
    return 'Esta cuenta está bloqueada hasta el $date. ¿Registrar igual?';
  }

  @override
  String savingsLockCertificateBody(String date) {
    return 'Este certificado vence el $date. ¿Registrar igual?';
  }

  @override
  String get savingsLockCancel => 'Cancelar';

  @override
  String get savingsLockConfirm => 'Registrar igual';

  @override
  String get guaranteeDialogTitle => '¿Sacar dinero que respalda un préstamo?';

  @override
  String get guaranteeShortfallBefore =>
      'Esta cuenta respalda un préstamo. Quedarías por debajo de lo comprometido por';

  @override
  String get guaranteeShortfallAfter => '. ¿Registrar igual?';

  @override
  String get guaranteeCommitted => 'Comprometido en garantía';

  @override
  String get guaranteeAvailable => 'Disponible';

  @override
  String guaranteeOfLoans(String names) {
    return 'En garantía de: $names';
  }

  @override
  String get savingsAccountCreatedYieldFailed =>
      'La cuenta se creó, pero el rendimiento no se guardó. Revisa los datos y guarda de nuevo.';

  @override
  String get savingsInterestCategoryError =>
      'No se pudo preparar la categoría de intereses. Inténtalo de nuevo.';

  @override
  String get certificateUnavailable =>
      'No se pudo calcular el certificado. Revisa su fecha de inicio y su plazo.';

  @override
  String get transactionGoalTitle => 'Movimiento de meta';

  @override
  String get transactionGoalOwned =>
      'Este movimiento pertenece a una meta. Se modifica desde la meta.';

  @override
  String get goalsTitle => 'Metas';

  @override
  String get goalsMoreSubtitle => 'Ahorra para lo que quieres, con fecha y ritmo';

  @override
  String get goalsAdd => 'Nueva meta';

  @override
  String get goalsSectionActive => 'Activas';

  @override
  String get goalsSectionAchieved => 'Logradas';

  @override
  String get goalsSectionArchived => 'Archivadas';

  @override
  String get goalsEmptyTitle => 'Aún no tienes metas';

  @override
  String get goalsEmptyMessage =>
      'Crea una meta para apartar dinero de una cuenta y seguir tu avance.';

  @override
  String get goalsLoadError => 'No se pudieron cargar las metas';

  @override
  String get goalsSelectOne => 'Elige una meta para ver su detalle';

  @override
  String get goalNotFound => 'La meta no existe';

  @override
  String goalPercent(int percent) {
    return '$percent % ahorrado';
  }

  @override
  String get goalOfTarget => 'de';

  @override
  String goalDeadline(String date) {
    return 'Fecha límite: $date';
  }

  @override
  String get goalNoDeadline => 'Sin fecha límite';

  @override
  String goalAccount(String account) {
    return 'En $account';
  }

  @override
  String goalAchievedOn(String date) {
    return 'Lograda el $date';
  }

  @override
  String get goalStatusBehind => 'Atrasada';

  @override
  String get goalStatusPastDeadline => 'Fecha pasada';

  @override
  String get goalStatusAchieved => 'Lograda';

  @override
  String get goalStatusArchived => 'Archivada';

  @override
  String get goalPaceTitle => 'Ritmo';

  @override
  String get goalPaceSuggested => 'Ritmo sugerido';

  @override
  String get goalPacePerMonth => 'al mes';

  @override
  String get goalPaceExpected => 'Para ir al día deberías llevar';

  @override
  String goalPaceAtThisRate(String date) {
    return 'A este ritmo llegas el $date';
  }

  @override
  String get goalPaceAtThisRateNever => 'A este ritmo tardarías más de 50 años';

  @override
  String get goalPaceAverage => 'Promedio de los últimos 3 meses';

  @override
  String get goalPaceNoData => 'Aporta para ver cuándo llegas a tu meta.';

  @override
  String goalPaceWithInterest(String date) {
    return 'Con intereses estimados llegas el $date';
  }

  @override
  String get goalPaceWithInterestNever => 'Con intereses estimados tardarías más de 50 años';

  @override
  String goalPacePastDeadline(String date) {
    return 'La fecha límite fue el $date y aún no llegas a la meta. Puedes editarla para poner otra fecha.';
  }

  @override
  String get goalBackingBefore => 'Faltan';

  @override
  String get goalBackingAfter => 'para respaldar tus metas';

  @override
  String get goalActionDeposit => 'Aportar';

  @override
  String get goalActionWithdraw => 'Retirar';

  @override
  String get goalActionAssign => 'Asignar lo que ya tengo';

  @override
  String get goalActionRelease => 'Liberar';

  @override
  String get goalEdit => 'Editar meta';

  @override
  String get goalArchive => 'Archivar';

  @override
  String get goalUnarchive => 'Restaurar';

  @override
  String get goalDelete => 'Eliminar meta';

  @override
  String get goalMoreActions => 'Más opciones';

  @override
  String get goalDeleteTitle => '¿Eliminar meta?';

  @override
  String goalDeleteBody(String name) {
    return 'Se borran «$name» y sus aportes. Sus transferencias quedan como movimientos normales.';
  }

  @override
  String get goalDialogCancel => 'Cancelar';

  @override
  String get goalDeleteConfirm => 'Eliminar';

  @override
  String get goalDeleted => 'Meta eliminada';

  @override
  String get goalArchivedMessage => 'Meta archivada';

  @override
  String get goalUnarchivedMessage => 'Meta restaurada';

  @override
  String get goalHistoryTitle => 'Historial';

  @override
  String get goalHistoryEmpty => 'Todavía no hay aportes.';

  @override
  String get goalKindDeposit => 'Aporte';

  @override
  String get goalKindWithdrawal => 'Retiro';

  @override
  String get goalKindAssign => 'Asignado';

  @override
  String get goalKindRelease => 'Liberado';

  @override
  String get goalContributionDelete => 'Borrar';

  @override
  String get goalContributionDeleteTitle => '¿Borrar este movimiento de la meta?';

  @override
  String get goalContributionDeleteBody =>
      'Si vino de una transferencia, la transferencia también se borra.';

  @override
  String get goalContributionDeleted => 'Movimiento borrado';

  @override
  String get goalMoneyDepositTitle => 'Aportar a la meta';

  @override
  String get goalMoneyWithdrawTitle => 'Retirar de la meta';

  @override
  String get goalMoneyAssignTitle => 'Asignar lo que ya tengo';

  @override
  String get goalMoneyReleaseTitle => 'Liberar de la meta';

  @override
  String goalMoneyAssignHint(String account) {
    return 'Aparta dinero que ya está en $account. No crea movimientos.';
  }

  @override
  String goalMoneyReleaseHint(String account) {
    return 'Devuelve dinero de la meta a lo no asignado de $account. No crea movimientos.';
  }

  @override
  String get goalMoneyAmount => 'Monto';

  @override
  String get goalMoneyAmountSent => 'Monto enviado';

  @override
  String get goalMoneyFromAccount => 'Desde la cuenta';

  @override
  String get goalMoneyToAccount => 'Hacia la cuenta';

  @override
  String goalMoneyArriving(String account) {
    return 'Monto que llega a $account';
  }

  @override
  String get goalMoneyArrivingHint => 'En la moneda de esa cuenta';

  @override
  String goalMoneyRate(String from, String base) {
    return 'Tasa $from → $base';
  }

  @override
  String goalMoneyRateHint(String from, String base) {
    return '1 $from = ? $base. Se guarda con el movimiento y no cambia después.';
  }

  @override
  String get goalMoneyDate => 'Fecha';

  @override
  String get goalMoneySave => 'Guardar';

  @override
  String get goalMoneySaved => 'Meta actualizada';

  @override
  String get goalMoneyNoAccounts => 'No tienes otra cuenta para mover el dinero.';

  @override
  String get goalErrorName => 'Escribe un nombre de 1 a 80 caracteres';

  @override
  String get goalErrorTarget => 'Escribe un objetivo mayor que cero';

  @override
  String get goalErrorAccount => 'Elige una cuenta activa que no sea de préstamo';

  @override
  String get goalErrorAccountLocked => 'Con aportes registrados no puedes cambiar la cuenta';

  @override
  String get goalErrorCurrency => 'La moneda debe ser la de la cuenta';

  @override
  String get goalErrorDeadline => 'La fecha límite debe ser posterior al inicio';

  @override
  String goalErrorNotes(int max) {
    return 'Las notas admiten hasta $max caracteres';
  }

  @override
  String get goalErrorAmountPositive => 'El monto debe ser mayor que cero';

  @override
  String get goalErrorAmount => 'Revisa el monto';

  @override
  String get goalErrorWithdrawTooMuch => 'No puedes retirar más de lo ahorrado en la meta';

  @override
  String get goalErrorReleaseTooMuch => 'No puedes liberar más de lo ahorrado en la meta';

  @override
  String get goalErrorAssignTooMuch => 'No puedes asignar más de lo no asignado de la cuenta';

  @override
  String get goalErrorOtherAccount => 'Elige otra cuenta';

  @override
  String get goalErrorToAmount => 'Indica el monto que llega';

  @override
  String get goalErrorRate => 'Indica una tasa válida';

  @override
  String get goalErrorMissingRate => 'Falta la tasa de cambio. Escríbela.';

  @override
  String get goalErrorDate => 'Fecha no válida';

  @override
  String get goalErrorDateBeforeStart => 'La fecha no puede ser anterior al inicio de la meta';

  @override
  String get goalErrorArchived => 'La meta está archivada';

  @override
  String get goalErrorContributionSpent =>
      'Ese dinero ya salió de la meta. Borra antes el retiro o la liberación.';

  @override
  String get goalErrorGeneric => 'No se pudo guardar. Revisa los datos.';

  @override
  String get accountDeleteHasTransactions =>
      'La cuenta tiene movimientos. Puedes archivarla en su lugar.';

  @override
  String get accountDeleteHasGoals =>
      'La cuenta tiene metas de ahorro. Bórralas o archiva la cuenta en su lugar.';

  @override
  String get accountDeletePaysInterest =>
      'La cuenta recibe el interés de un certificado. Cambia la cuenta de pago primero.';

  @override
  String get accountDeleteHasRecurring =>
      'Un movimiento recurrente usa la cuenta. Bórralo o cámbiale la cuenta primero.';

  @override
  String get accountDeleteHasLoans =>
      'Un préstamo o un plan de tarjeta usa la cuenta. Cámbialo o bórralo primero.';

  @override
  String get goalFormNewTitle => 'Nueva meta';

  @override
  String get goalFormEditTitle => 'Editar meta';

  @override
  String get goalFormTemplateChristmas => 'Ahorro navideño';

  @override
  String get goalTemplateChristmasName => 'Ahorro navideño';

  @override
  String get goalFormTemplateHint => 'Plantilla';

  @override
  String get goalFormName => 'Nombre';

  @override
  String get goalFormAccount => 'Cuenta donde ahorras';

  @override
  String get goalFormTarget => 'Objetivo';

  @override
  String get goalFormStart => 'Inicio';

  @override
  String get goalFormHasDeadline => 'Con fecha límite';

  @override
  String get goalFormDeadline => 'Fecha límite';

  @override
  String get goalFormColor => 'Color';

  @override
  String get goalFormNotes => 'Notas (opcional)';

  @override
  String get goalFormCreate => 'Crear meta';

  @override
  String get goalFormSave => 'Guardar cambios';

  @override
  String get goalFormLoadError => 'No se pudo cargar la meta';

  @override
  String get goalFormNoAccounts => 'Primero crea una cuenta donde guardar el dinero de la meta.';

  @override
  String get goalSaved => 'Meta guardada';

  @override
  String get loanSummaryRealCost => 'Costo real';

  @override
  String get loanSummaryInterestPaid => 'Rédito pagado';

  @override
  String get loanSummaryPrincipalPaid => 'Capital pagado';

  @override
  String get loanScheduleInsurance => 'Seguro';

  @override
  String get loanRatesTitle => 'Historial de tasas';

  @override
  String get loanRatesInitial => 'Tasa inicial';

  @override
  String loanRatesFrom(String date) {
    return 'Desde $date';
  }

  @override
  String loanInsuranceSince(String date) {
    return 'Desde $date';
  }

  @override
  String get loanInterestOnlyStuckTitle => 'Tu deuda no está bajando';

  @override
  String get loanInterestOnlyStuckBody =>
      'Los últimos 3 pagos fueron solo rédito. Abona a capital para reducir el saldo.';

  @override
  String get loanActionChangeRate => 'Cambiar tasa';

  @override
  String get loanActionUndoRate => 'Deshacer último cambio de tasa';

  @override
  String get loanRateSheetTitle => 'Cambiar tasa';

  @override
  String get loanRateSheetHint =>
      'Se recalculan las cuotas pendientes que vencen desde esa fecha. Las pagadas no cambian.';

  @override
  String get loanRateEffective => 'Vigente desde';

  @override
  String get loanRateSave => 'Guardar tasa';

  @override
  String get loanRateSaved => 'Tasa cambiada';

  @override
  String get loanRateUndone => 'Cambio de tasa deshecho';

  @override
  String get loanRateDateInvalid =>
      'La fecha debe ser posterior al inicio del préstamo y al último cambio de tasa';

  @override
  String get loanRateInvalid => 'La tasa no es válida para este préstamo';

  @override
  String get loanRateFailed => 'No se pudo cambiar la tasa';

  @override
  String get loanRateUndoFailed =>
      'No se pudo deshacer: ya hay pagos en cuotas posteriores al cambio';

  @override
  String loanPayLateFee(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Mora por $days días de atraso',
      one: 'Mora por 1 día de atraso',
    );
    return '$_temp0';
  }

  @override
  String get loanPayLateFeeHint => 'Se cobra aparte de la cuota. Ponla en 0 para no cobrarla.';

  @override
  String get loanExtraPenalty => 'Penalidad por pago anticipado';

  @override
  String get loanExtraPenaltyHint =>
      'Se cobra aparte del capital abonado. Ponla en 0 para no cobrarla.';

  @override
  String get loanExtraSavingNet => 'Ahorro neto de interés:';

  @override
  String get loanPayExtraTitle => 'Abono a capital';

  @override
  String get loanPayExtraAmount => 'Se abona a capital';

  @override
  String get loanInsuranceSaved => 'Seguro guardado';

  @override
  String get loanInsuranceChange => 'Cambiar monto';

  @override
  String get loanInsuranceEnd => 'Terminar';

  @override
  String get loanInsuranceSave => 'Guardar seguro';

  @override
  String get loanInsuranceChangeTitle => 'Cambiar el monto del seguro';

  @override
  String get loanInsuranceChangeFrom => 'Nuevo monto desde';

  @override
  String get loanInsuranceChangeSave => 'Guardar cambio';

  @override
  String get loanInsuranceEndTitle => 'Terminar el seguro';

  @override
  String get loanInsuranceEndFrom => 'Deja de cobrarse desde';

  @override
  String get loanInsuranceEndSave => 'Terminar seguro';

  @override
  String get loanInsuranceAmountInvalid => 'El monto debe ser mayor que cero';

  @override
  String get loanInsuranceDateInvalid =>
      'La fecha debe ser posterior al inicio del seguro y no anterior al inicio del préstamo';

  @override
  String get loanInsuranceFailed => 'No se pudo guardar el seguro';

  @override
  String get loanInsuranceNameTooLong => 'El nombre del seguro es demasiado largo';

  @override
  String get cardCycleTitle => 'Este ciclo';

  @override
  String get cardCycleSpent => 'Gastado desde el corte';

  @override
  String cardCycleNextStatement(String date) {
    return 'Próximo corte: $date';
  }

  @override
  String get cardCycleNoStatementDay =>
      'Indica el día de corte de la tarjeta para ver el ciclo y lo que toca pagar.';

  @override
  String get cardDueTitle => 'A pagar';

  @override
  String cardDueAmount(String date) {
    return 'Del corte del $date';
  }

  @override
  String cardDueDate(String date) {
    return 'Fecha límite: $date';
  }

  @override
  String get cardDueNoPaymentDay => 'Sin día de pago';

  @override
  String cardDueIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Vence en $days días',
      one: 'Vence mañana',
      zero: 'Vence hoy',
    );
    return '$_temp0';
  }

  @override
  String get cardMinPayment => 'Pago mínimo';

  @override
  String get cardMinPaymentNone => 'Sin anotar';

  @override
  String get cardMinPaymentEdit => 'Anotar pago mínimo';

  @override
  String cardMinPaymentTitle(String date) {
    return 'Pago mínimo del corte del $date';
  }

  @override
  String get cardMinPaymentField => 'Pago mínimo';

  @override
  String get cardMinPaymentSave => 'Guardar';

  @override
  String get cardMinPaymentClear => 'Quitar';

  @override
  String get cardMinPaymentCancel => 'Cancelar';

  @override
  String get cardMinPaymentSaved => 'Pago mínimo guardado';

  @override
  String get cardPay => 'Pagar tarjeta';

  @override
  String get cardPlansTitle => 'Cuotas';

  @override
  String get cardPlansEmpty => 'Sin compras en cuotas ni extrafinanciamientos.';

  @override
  String get cardPlansAdd => 'Nuevo plan';

  @override
  String get cardPlanKindExtraFinancing => 'Extrafinanciamiento';

  @override
  String get cardPlanKindInstallmentPurchase => 'Compra en cuotas';

  @override
  String cardPlanProgress(int paid, int total) {
    return '$paid de $total cuotas pagadas';
  }

  @override
  String cardPlanNext(String date) {
    return 'Próxima cuota $date';
  }

  @override
  String get cardPlanLeft => 'Falta por pagar';

  @override
  String get cardPlanDone => 'Pagado';

  @override
  String get cardPlanManualNotice => 'Deshiciste una cuota: ya no se cobra sola, págala a mano.';

  @override
  String get cardPlanInstallmentManual => 'Págala a mano';

  @override
  String get cardPlanFormNew => 'Nuevo plan de tarjeta';

  @override
  String get cardPlanFormEdit => 'Editar plan';

  @override
  String get cardPlanFormName => 'Nombre';

  @override
  String get cardPlanFormNameHint => 'Ej.: Nevera';

  @override
  String get cardPlanFormPrincipal => 'Monto';

  @override
  String get cardPlanFormTerm => 'Número de cuotas';

  @override
  String get cardPlanFormRateMonthly => 'Mensual';

  @override
  String get cardPlanFormRateAnnual => 'Anual';

  @override
  String get cardPlanFormRateMonthlyField => 'Tasa mensual (%)';

  @override
  String get cardPlanFormRateAnnualField => 'Tasa anual (%)';

  @override
  String get cardPlanFormRateHint => '0 si no tiene interés';

  @override
  String get cardPlanFormStartOn => 'Fecha de la compra o del desembolso';

  @override
  String get cardPlanFormFirstDueOn => 'Primera cuota';

  @override
  String get cardPlanFormReceived => 'Ya recibí el dinero';

  @override
  String get cardPlanFormReceivedHint =>
      'No se registra el desembolso: el saldo de tus cuentas ya lo incluye. Indica las cuotas ya pagadas.';

  @override
  String get cardPlanFormDestination => 'Cuenta que recibe el dinero';

  @override
  String get cardPlanFormDestinationRequired => 'Elige la cuenta que recibe el dinero';

  @override
  String cardPlanFormDestinationAmount(String currency) {
    return 'Monto recibido en $currency';
  }

  @override
  String get cardPlanFormCategory => 'Categoría de la compra';

  @override
  String get cardPlanFormCategoryRequired => 'Elige la categoría de la compra';

  @override
  String get cardPlanFormNameRequired => 'Escribe un nombre';

  @override
  String get cardPlanFormLocked =>
      'Este plan ya tiene cuotas cobradas: el monto, las fechas y las condiciones no se pueden cambiar. Puedes cambiar el nombre y la categoría.';

  @override
  String cardPlanFormMissingRate(String from, String to, String date) {
    return 'Falta la tasa de cambio $from → $to del $date o de antes. Agrégala en Tasas de cambio y vuelve a guardar.';
  }

  @override
  String get cardPlanFormAddRate => 'Agregar tasa';

  @override
  String get cardPlanFormSave => 'Guardar plan';

  @override
  String get cardPlanSaved => 'Plan guardado';

  @override
  String get purchasesTitle => 'Compras en línea';

  @override
  String get purchasesMoreSubtitle => 'Calculadora de aduana, pedidos y couriers';

  @override
  String get couriersTitle => 'Couriers';

  @override
  String get couriersSubtitle => 'Tarifas de tus casilleros';

  @override
  String get couriersAdd => 'Nuevo courier';

  @override
  String get couriersEditTitle => 'Editar courier';

  @override
  String get couriersNewTitle => 'Nuevo courier';

  @override
  String get couriersEmptyTitle => 'Aún no tienes couriers';

  @override
  String get couriersEmptyMessage =>
      'Agrega tu casillero con su precio por libra y su cargo fijo para estimar el costo de tus compras.';

  @override
  String get couriersLoadError => 'No se pudieron cargar los couriers';

  @override
  String get courierName => 'Nombre';

  @override
  String get courierNameHint => 'Ej. Casillero Miami';

  @override
  String get courierCurrency => 'Moneda de las tarifas';

  @override
  String get courierPerLb => 'Precio por libra';

  @override
  String get courierFixedFee => 'Cargo fijo por paquete';

  @override
  String get courierPerLbShort => 'por libra';

  @override
  String get courierFixedShort => 'fijo';

  @override
  String get courierSave => 'Guardar';

  @override
  String get courierDelete => 'Eliminar';

  @override
  String get courierSaved => 'Courier guardado';

  @override
  String get courierDeleted => 'Courier eliminado';

  @override
  String get courierDeleteTitle => 'Eliminar courier';

  @override
  String get courierDeleteMessage => 'Las compras que ya lo usan conservan sus datos.';

  @override
  String get courierCancel => 'Cancelar';

  @override
  String get customsTitle => 'Ajustes de aduana';

  @override
  String get customsHelp =>
      'Valores por defecto para estimar impuestos. Puedes ajustarlos en cada compra.';

  @override
  String get customsThreshold => 'Límite libre de impuestos (USD)';

  @override
  String get customsItbis => 'ITBIS';

  @override
  String get customsDuty => 'Arancel por defecto';

  @override
  String get customsSave => 'Guardar ajustes';

  @override
  String get customsSaved => 'Ajustes guardados';

  @override
  String get customsInvalidPercent => 'Escribe un porcentaje entre 0 y 100';

  @override
  String get purchasesSettingsTitle => 'Ajustes de compras';

  @override
  String get purchasesSettingsTooltip => 'Couriers y ajustes de aduana';

  @override
  String get purchasesNew => 'Nueva compra';

  @override
  String get purchasesEmptyTitle => 'Aún no tienes compras en línea';

  @override
  String get purchasesEmptyMessage =>
      'Calcula cuánto te costará un pedido con aduana y courier, y guárdalo para compararlo con lo que pagues de verdad.';

  @override
  String get purchasesLoadError => 'No se pudieron cargar las compras';

  @override
  String get purchaseStatusOrdered => 'Pedida';

  @override
  String get purchaseStatusReceived => 'Recibida';

  @override
  String get purchaseStatusCancelled => 'Cancelada';

  @override
  String purchaseOrderedOn(String date) {
    return 'Pedida el $date';
  }

  @override
  String get calcTitle => 'Calculadora de aduana';

  @override
  String get calcPrice => 'Precio (USD)';

  @override
  String get calcShipping => 'Envío a Miami (USD)';

  @override
  String get calcWeight => 'Peso (lb)';

  @override
  String get calcWeightHelp => 'Se cobra por libra completa.';

  @override
  String get calcCourier => 'Courier';

  @override
  String get calcNoCourier => 'Sin courier';

  @override
  String calcCourierOverride(String currency) {
    return 'Courier (monto manual, $currency)';
  }

  @override
  String get calcCourierOverrideHint => 'Déjalo vacío para calcularlo por libra.';

  @override
  String get calcDuty => 'Arancel (%)';

  @override
  String calcRate(String from, String to) {
    return 'Tasa $from → $to';
  }

  @override
  String get calcRateRequired => 'No hay una tasa guardada: escríbela para calcular.';

  @override
  String get calcRateInvalid => 'Escribe una tasa válida';

  @override
  String get calcInvalidValue => 'Revisa este valor';

  @override
  String get calcInvalidWeight => 'Usa un número con un decimal como máximo';

  @override
  String get calcBreakdown => 'Desglose estimado';

  @override
  String get calcCif => 'Valor CIF (precio + envío)';

  @override
  String get calcTaxesNone => 'No paga impuestos';

  @override
  String get calcTaxesApply => 'Paga impuestos';

  @override
  String get calcThreshold => 'Límite libre de impuestos';

  @override
  String get calcDutyLine => 'Arancel';

  @override
  String get calcItbisLine => 'ITBIS';

  @override
  String get calcLineProduct => 'Producto';

  @override
  String calcLineCourier(int lb) {
    return 'Courier ($lb lb)';
  }

  @override
  String get calcLineTaxes => 'Impuestos y aduana';

  @override
  String get calcLineTotal => 'Total estimado';

  @override
  String get calcDisclaimer => 'Es una estimación; aduanas y el courier deciden el monto final.';

  @override
  String get calcSave => 'Guardar como compra';

  @override
  String get calcNameLabel => 'Nombre de la compra';

  @override
  String get calcNameSave => 'Guardar';

  @override
  String get calcNameCancel => 'Cancelar';

  @override
  String get detailEstimated => 'Estimado';

  @override
  String get detailReal => 'Real';

  @override
  String get detailProduct => 'Producto';

  @override
  String get detailCourier => 'Courier';

  @override
  String get detailTaxes => 'Impuestos y aduana';

  @override
  String get detailTotal => 'Total';

  @override
  String get detailDifference => 'Diferencia con el estimado';

  @override
  String get detailPlanNote => 'Pagado en cuotas con una tarjeta';

  @override
  String get detailReceive => 'Recibí el paquete';

  @override
  String get detailCancel => 'Cancelar compra';

  @override
  String get detailCancelTitle => 'Cancelar compra';

  @override
  String get detailCancelMessage =>
      'La compra queda como cancelada. No se crea ni se cambia ningún gasto.';

  @override
  String get detailCancelKeep => 'Conservar';

  @override
  String get detailCancelConfirm => 'Cancelar compra';

  @override
  String get detailDelete => 'Eliminar';

  @override
  String get detailDeleteTitle => 'Eliminar compra';

  @override
  String get detailDeleteMessage => 'Los gastos enlazados se conservan; solo se quita la compra.';

  @override
  String get detailDeleteConfirm => 'Eliminar';

  @override
  String get detailNotFound => 'No se encontró la compra';

  @override
  String get detailLoadError => 'No se pudo cargar la compra';

  @override
  String detailCurrencyMismatch(String purchase, String base) {
    return 'Esta compra se estimó en $purchase y tu moneda base ahora es $base. No se puede recibir sin mezclar monedas.';
  }

  @override
  String get receiveTitle => 'Recibí el paquete';

  @override
  String get receiveSubtitle => 'Anota lo que pagaste de verdad. Cada parte es opcional.';

  @override
  String get receiveProduct => 'Producto';

  @override
  String get receiveProductNew => 'Nuevo gasto';

  @override
  String get receiveProductLink => 'Enlazar gasto existente';

  @override
  String get receiveProductPlan => 'Enlazar plan de cuotas';

  @override
  String get receiveProductNone => 'No registrar todavía';

  @override
  String get receiveExpense => 'Gasto';

  @override
  String get receiveNoExpenses => 'No tienes gastos libres para enlazar.';

  @override
  String get receivePlan => 'Plan de cuotas';

  @override
  String get receiveNoPlans => 'No tienes planes de cuotas libres para enlazar.';

  @override
  String get receiveAccount => 'Cuenta';

  @override
  String get receiveAmount => 'Monto';

  @override
  String get receiveDate => 'Fecha';

  @override
  String receiveRate(String from, String to) {
    return 'Tasa $from → $to';
  }

  @override
  String get receiveRateHelp => 'Déjala vacía para usar la última tasa guardada.';

  @override
  String get receiveCourierSwitch => 'Registrar el gasto del courier';

  @override
  String get receiveTaxesSwitch => 'Registrar impuestos y aduana';

  @override
  String get receiveSave => 'Registrar recepción';

  @override
  String get receiveDone => 'Compra recibida';

  @override
  String get receiveAmountInvalid => 'Escribe un monto mayor que cero';

  @override
  String get receiveRateInvalid => 'Escribe una tasa válida';

  @override
  String get receivePickRequired => 'Elige una opción';

  @override
  String get receiveNoAccounts => 'Primero crea una cuenta para registrar el gasto.';

  @override
  String get accountTitle => 'Cuenta';

  @override
  String get accountMoreSubtitle => 'Cerrar sesión o eliminar la cuenta';

  @override
  String get accountSignedInAs => 'Sesión iniciada con';

  @override
  String get welcomeSignIn => 'Iniciar sesión';

  @override
  String get welcomeSignUp => 'Crear cuenta';

  @override
  String get welcomeLogoLabel => 'Logo de Finan';

  @override
  String get authSignInTitle => 'Iniciar sesión';

  @override
  String get authSignUpTitle => 'Crear cuenta';

  @override
  String get authEmailHint => 'Te enviaremos un código de 6 dígitos. No necesitas contraseña.';

  @override
  String get authSendCode => 'Enviar código';

  @override
  String get signInEmailLabel => 'Correo';

  @override
  String get signInCodeTitle => 'Escribe el código';

  @override
  String signInCodeSentTo(String email) {
    return 'Enviamos un código de 6 dígitos a $email';
  }

  @override
  String get signInCodeHint =>
      'Si no lo ves, míralo en Spam. Si pediste varios, solo sirve el último.';

  @override
  String get signInCodeLabel => 'Código de 6 dígitos';

  @override
  String get signInCodeAction => 'Entrar';

  @override
  String get signInResend => 'Reenviar código';

  @override
  String signInResendIn(int seconds) {
    return 'Reenviar código en $seconds s';
  }

  @override
  String get signInChangeEmail => 'Cambiar correo';

  @override
  String get signOutAction => 'Cerrar sesión';

  @override
  String get signOutConfirmTitle => '¿Cerrar sesión?';

  @override
  String get signOutConfirmBody =>
      'Los datos de este dispositivo se conservan. Podrás volver a entrar cuando quieras.';

  @override
  String get signOutConfirmBodyDelete =>
      'Los datos de esta cuenta se borrarán de este dispositivo. Lo que ya se subió volverá a bajar cuando entres de nuevo.';

  @override
  String get localDataDeleteFailed =>
      'No se pudieron borrar todos los datos de este dispositivo. Se intentará de nuevo al abrir la app.';

  @override
  String get localDataDeleteFailedNoRetry =>
      'No se pudieron borrar todos los datos de este dispositivo. Para borrarlos, entra y cierra sesión otra vez con la casilla marcada.';

  @override
  String get accountCancel => 'Cancelar';

  @override
  String get deleteAccountAction => 'Eliminar mi cuenta';

  @override
  String get deleteAccountTitle => 'Eliminar tu cuenta';

  @override
  String get deleteAccountBody =>
      'Se borra tu cuenta, los datos guardados en el servidor y los datos de esta cuenta en este dispositivo.';

  @override
  String get deleteAccountTypePrompt => 'Para confirmar, escribe ELIMINAR';

  @override
  String get deleteAccountConfirm => 'Eliminar cuenta';

  @override
  String get deleteAccountDone => 'Cuenta eliminada. Sus datos se borraron de este dispositivo.';

  @override
  String get deleteAccountDoneLocalFailed =>
      'Cuenta eliminada, pero no se pudieron borrar todos sus datos de este dispositivo. Se intentará de nuevo al abrir la app.';

  @override
  String get deleteAccountDoneLocalFailedNoRetry =>
      'Cuenta eliminada, pero no se pudieron borrar todos sus datos de este dispositivo. Lo que quedó sigue guardado aquí.';

  @override
  String get offlineBanner =>
      'Sin conexión. Tus datos se guardan en este dispositivo y se subirán cuando vuelva la conexión.';

  @override
  String syncLastSuccess(String when) {
    return 'Sincronizado $when';
  }

  @override
  String get syncWhenJustNow => 'hace un momento';

  @override
  String syncWhenMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count min',
      one: 'hace 1 min',
    );
    return '$_temp0';
  }

  @override
  String syncWhenHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count h',
      one: 'hace 1 h',
    );
    return '$_temp0';
  }

  @override
  String syncWhenDate(String date) {
    return 'el $date';
  }

  @override
  String get syncNever => 'Aún no se ha sincronizado';

  @override
  String get syncRunning => 'Sincronizando…';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios por subir',
      one: '1 cambio por subir',
    );
    return '$_temp0';
  }

  @override
  String syncRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios no se pudieron subir',
      one: '1 cambio no se pudo subir',
    );
    return '$_temp0';
  }

  @override
  String get syncNow => 'Sincronizar ahora';

  @override
  String get signOutDeleteLocal => 'Borrar también los datos de este dispositivo';

  @override
  String get signOutDeleteLocalUnknown =>
      'No se pudo comprobar si tienes cambios sin subir. Si borras los datos de este dispositivo, se pierden los que no se hayan subido.';

  @override
  String signOutDeleteLocalWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tienes $count cambios sin subir. Si borras los datos de este dispositivo, se pierden.',
      one: 'Tienes 1 cambio sin subir. Si borras los datos de este dispositivo, se pierde.',
    );
    return '$_temp0';
  }

  @override
  String get txKindOwnAccounts => 'Entre mis cuentas';

  @override
  String get txTransferHint => '¿Le pagaste a alguien por transferencia? Regístralo como gasto.';

  @override
  String get txTransferHintAction => 'Registrar como gasto';

  @override
  String get txPaidToLabel => 'Pagado a (opcional)';

  @override
  String get txPaidToHelper =>
      'Por seguridad, anota solo los últimos 4 dígitos de la cuenta a la que transferiste.';

  @override
  String get categoryFieldLabel => 'Categoría';

  @override
  String get categoryPickerSearch => 'Buscar';

  @override
  String get categoryPickerRecents => 'Recientes';

  @override
  String get categoryPickerNone => 'Sin categoría';

  @override
  String categoryPickerGeneral(String name) {
    return '$name (general)';
  }

  @override
  String get categoryPickerBack => 'Volver';

  @override
  String get setupDownloading => 'Bajando tus datos…';

  @override
  String get setupNeedsConnection => 'Necesitas conexión para la primera vez con esta cuenta';

  @override
  String get setupFailed => 'No pudimos preparar tus datos en este dispositivo. Intenta de nuevo.';

  @override
  String get setupRetry => 'Reintentar';

  @override
  String get setupHiddenLocalData =>
      'Este dispositivo guarda datos de antes de tener cuenta. No se mezclaron con los de esta cuenta y siguen aquí.';

  @override
  String get startFailed =>
      'No pudimos abrir tu sesión en este dispositivo. Tus datos siguen guardados. Intenta de nuevo.';

  @override
  String get updateSearch => 'Buscar actualización';

  @override
  String updateCurrentVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get updateSearching => 'Buscando…';

  @override
  String get updateNone => 'Ya tienes la última versión';

  @override
  String updateTitle(String version) {
    return 'Hay una versión nueva: $version';
  }

  @override
  String get updateNotes => 'Novedades';

  @override
  String get updateLater => 'Ahora no';

  @override
  String get updateInstall => 'Actualizar';

  @override
  String updateDownloading(int percent) {
    return 'Descargando… $percent %';
  }

  @override
  String get updateInstalling => 'Abriendo el instalador…';

  @override
  String get updateCancel => 'Cancelar';

  @override
  String get updateRetry => 'Reintentar';

  @override
  String get updatePermission =>
      'Android necesita tu permiso para que Finan instale su actualización. Actívalo en los ajustes, vuelve aquí y toca Actualizar.';

  @override
  String get updateOpenSettings => 'Abrir ajustes';

  @override
  String get lockTitle => 'Escribe tu PIN';

  @override
  String lockPinLabel(int count) {
    return 'PIN, $count de 6 dígitos';
  }

  @override
  String get lockBackspace => 'Borrar';

  @override
  String lockWrong(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'Te quedan $left intentos',
      one: 'Te queda 1 intento',
    );
    return 'PIN incorrecto. $_temp0 antes de esperar.';
  }

  @override
  String lockWait(String time) {
    return 'Demasiados intentos. Prueba de nuevo en $time.';
  }

  @override
  String get lockWrongNoCount => 'PIN incorrecto.';

  @override
  String get lockFailed =>
      'No pudimos comprobar el PIN. Revisa que haya espacio libre e intenta de nuevo.';

  @override
  String get lockUnreadable =>
      'No pudimos leer tu PIN en este dispositivo. Tus datos siguen guardados.';

  @override
  String get lockRetry => 'Reintentar';

  @override
  String get lockForgot => 'Olvidé mi PIN';

  @override
  String get lockBiometricsAction => 'Usar huella o rostro';

  @override
  String get lockBiometricsTitle => 'Desbloquear Finan';

  @override
  String get lockBiometricsReason => 'Usa tu huella o rostro para abrir Finan';

  @override
  String get lockBiometricsCancel => 'Usar PIN';

  @override
  String get lockCovered => 'Finan está oculta';

  @override
  String get forgotPinTitle => 'Crear otro PIN';

  @override
  String forgotPinBody(String email) {
    return 'Te enviaremos un código a $email. Con él puedes crear otro PIN. Tus datos no se tocan.';
  }

  @override
  String get forgotPinSend => 'Enviar código';

  @override
  String get forgotPinConfirm => 'Continuar';

  @override
  String get newPinTitle => 'Elige un PIN de 6 dígitos';

  @override
  String get newPinRepeat => 'Escríbelo otra vez';

  @override
  String get newPinMismatch => 'Los PIN no coinciden. Empieza de nuevo.';

  @override
  String get newPinWeak => 'Ese PIN es muy fácil de adivinar. Elige otro.';

  @override
  String get currentPinTitle => 'Escribe tu PIN actual';

  @override
  String get securityTitle => 'Seguridad';

  @override
  String get securityMoreSubtitle => 'Bloqueo con PIN y privacidad';

  @override
  String get securityPinSwitch => 'Bloquear con PIN';

  @override
  String get securityPinSwitchHelp => 'Pide el PIN al abrir Finan en este dispositivo';

  @override
  String get securityChangePin => 'Cambiar PIN';

  @override
  String get securityBiometrics => 'Huella o rostro';

  @override
  String get securityBiometricsHelp => 'Sirve cualquier huella o rostro registrado en el teléfono';

  @override
  String get securityDelay => 'Bloquear al salir';

  @override
  String get securityDelayNow => 'Al momento';

  @override
  String securityDelayMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Después de $minutes minutos',
      one: 'Después de 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get securityHideOnBlur => 'Ocultar al cambiar de ventana';

  @override
  String get securityHideOnBlurHelp => 'Tapa Finan mientras usas otra ventana';

  @override
  String get securityBlockScreenshots => 'Impedir capturas de pantalla';

  @override
  String get securityNotChanged => 'No pudimos cambiarlo. Intenta de nuevo.';

  @override
  String get securityLimits =>
      'El PIN protege la pantalla. No cifra los archivos guardados en este dispositivo.';

  @override
  String get securityNoRecovery =>
      'Esta versión no tiene cuenta: si olvidas el PIN, no podrás recuperarlo.';

  @override
  String get moreLocalOnly => 'Tus datos se guardan solo en este dispositivo.';

  @override
  String get backupTitle => 'Respaldo e importación';

  @override
  String get backupExport => 'Exportar';

  @override
  String get backupImport => 'Importar';

  @override
  String get backupEncrypted => 'Respaldo cifrado';

  @override
  String get backupEncryptedHint => 'Todo, protegido con una contraseña';

  @override
  String get backupPlain => 'Respaldo sin cifrar (JSON)';

  @override
  String get backupPlainHint => 'Cualquiera que tenga el archivo puede leerlo';

  @override
  String get backupPlainConfirm =>
      'Este archivo lleva todas tus cuentas y movimientos. Cualquiera que lo abra podrá leerlos.';

  @override
  String get backupPlainSave => 'Guardar sin cifrar';

  @override
  String get backupCsv => 'Movimientos (CSV)';

  @override
  String get backupCsvHint => 'Para Excel u hojas de cálculo. Sin cifrar';

  @override
  String get backupRestore => 'Restaurar respaldo';

  @override
  String get backupRestoreHint => 'Cifrado o sin cifrar. Verás un resumen antes de aplicar cambios';

  @override
  String get backupStatement => 'Extracto bancario (CSV)';

  @override
  String get backupStatementHint => 'Asigna las columnas y revisa antes de importar';

  @override
  String get backupFooter =>
      'Guarda tus respaldos fuera de este dispositivo. Los cifrados solo se abren en Finan 0.0.9 o posterior.';

  @override
  String get backupSaved => 'Respaldo guardado';

  @override
  String get backupCsvSaved => 'CSV guardado';

  @override
  String get backupEncrypting => 'Cifrando…';

  @override
  String get backupPassword => 'Contraseña';

  @override
  String get backupPasswordRepeat => 'Repite la contraseña';

  @override
  String get backupPasswordShow => 'Mostrar contraseña';

  @override
  String get backupPasswordWarning =>
      'Si olvidas esta contraseña, nadie podrá abrir este respaldo. Finan no la guarda.';

  @override
  String backupPasswordShort(int count) {
    return 'Usa al menos $count caracteres';
  }

  @override
  String get backupPasswordsDiffer => 'Las contraseñas no coinciden';

  @override
  String get backupSave => 'Guardar respaldo';

  @override
  String get backupCancel => 'Cancelar';

  @override
  String get backupOpenTitle => 'Respaldo protegido';

  @override
  String get backupOpenMessage => 'Escribe la contraseña con la que lo guardaste.';

  @override
  String get backupOpen => 'Abrir';

  @override
  String get backupOpening => 'Abriendo…';

  @override
  String get inboxTitle => 'Pendientes de revisión';

  @override
  String get inboxMoreSubtitle => 'Alertas del banco por aprobar';

  @override
  String get inboxPaste => 'Pegar alerta';

  @override
  String get inboxPasteHint =>
      'Pega aquí el texto de la alerta de tu banco (correo, SMS o notificación).';

  @override
  String get inboxRead => 'Leer';

  @override
  String get inboxApprove => 'Aprobar';

  @override
  String get inboxEdit => 'Editar';

  @override
  String get inboxDiscard => 'Descartar';

  @override
  String inboxApproveReady(int count) {
    return 'Aprobar listos ($count)';
  }

  @override
  String inboxHomeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count movimientos por revisar',
      one: '1 movimiento por revisar',
    );
    return '$_temp0';
  }

  @override
  String get inboxReady => 'Listo';

  @override
  String get inboxMissingAccount => 'Falta cuenta';

  @override
  String get inboxMissingDestination => 'Falta cuenta destino';

  @override
  String inboxDestination(String account) {
    return 'Entrará a $account';
  }

  @override
  String get inboxCreateWallet => 'Crear Cartera/monedero';

  @override
  String get inboxChooseWallet => 'Elegir cartera';

  @override
  String get inboxChooseWalletTitle => '¿A qué cartera entran los retiros?';

  @override
  String get inboxChooseWalletBody =>
      'Los próximos retiros también entrarán ahí. Puedes cambiarla al editar la cuenta.';

  @override
  String get inboxWalletName => 'Cartera/monedero';

  @override
  String get inboxWalletCreatedTitle => 'Cartera creada';

  @override
  String get inboxWalletCreatedOk => 'Entendido';

  @override
  String get inboxWalletCreated =>
      'Empieza con saldo 0. Si ya tenías efectivo, edita su saldo inicial en Cuentas.';

  @override
  String get inboxNeedsRate => 'Necesita tasa';

  @override
  String get inboxCurrencyMismatch => 'Moneda distinta de la cuenta';

  @override
  String get inboxPossibleDuplicate => 'Posible duplicado';

  @override
  String get inboxDeclined => 'Declinada: no se registra';

  @override
  String get inboxDamaged => 'Dañado';

  @override
  String get inboxUnreadable => 'No se pudo leer';

  @override
  String get inboxNoAmount => 'No encontramos un monto en este texto';

  @override
  String get inboxAlreadyPasted => 'Ya pegaste esta alerta';

  @override
  String get inboxOcrCheckNumbers =>
      'Revisa el monto y la fecha: el lector de imágenes puede confundir números.';

  @override
  String get inboxShareNoText => 'No encontramos texto en lo que compartiste.';

  @override
  String get inboxOcrNoText => 'No encontramos texto en la captura.';

  @override
  String get inboxOcrReading => 'Leyendo la captura…';

  @override
  String get inboxOcrButton => 'Leer de una captura';

  @override
  String get inboxOcrReplaceTitle => '¿Reemplazar el texto?';

  @override
  String get inboxOcrReplaceBody => 'El texto que escribiste se cambiará por el de la captura.';

  @override
  String get inboxOcrReplace => 'Reemplazar';

  @override
  String get inboxOcrReplaceCancel => 'Cancelar';

  @override
  String get inboxOcrTooLarge => 'La imagen es muy grande o no se puede abrir.';

  @override
  String get inboxOcrUnreadable => 'La imagen es muy grande o no se puede abrir.';

  @override
  String get inboxOcrNoLanguage =>
      'Windows no tiene un idioma con reconocimiento de texto. Agrégalo en Configuración > Hora e idioma.';

  @override
  String get inboxOcrNeedsConnection =>
      'Necesitas conexión la primera vez que lees una captura en la web.';

  @override
  String inboxApprovedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aprobados',
      one: '1 aprobado',
    );
    return '$_temp0';
  }

  @override
  String inboxFailedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no se pudieron aprobar',
      one: '1 no se pudo aprobar',
    );
    return '$_temp0';
  }

  @override
  String get inboxApproved => 'Movimiento aprobado';

  @override
  String get inboxDiscarded => 'Descartado';

  @override
  String get inboxUndo => 'Deshacer';

  @override
  String get inboxEmptyTitle => 'No tienes movimientos por revisar';

  @override
  String get inboxEmptyMessage =>
      'Pega la alerta de tu banco y Finan la convierte en un movimiento para que la revises.';

  @override
  String get inboxNoDescription => 'Sin descripción';

  @override
  String inboxSuggestedCategory(String category) {
    return 'Categoría sugerida: $category';
  }

  @override
  String get inboxError => 'No se pudo completar. Intenta de nuevo.';

  @override
  String get inboxNotifEntry => 'Leer notificaciones';

  @override
  String get inboxNotifIntro =>
      'Finan leerá solo las notificaciones de las apps que elijas. Lo que encuentre irá a Pendientes; nada se registra sin tu aprobación.';

  @override
  String get inboxNotifSwitch => 'Leer notificaciones del banco';

  @override
  String get inboxNotifSwitchNeedsAccess => 'Da acceso primero';

  @override
  String get inboxNotifSwitchNeedsApp => 'Marca al menos una app';

  @override
  String get inboxNotifAccessGranted => 'Acceso del sistema: dado';

  @override
  String get inboxNotifAccessMissing => 'Acceso del sistema: falta';

  @override
  String get inboxNotifGiveAccess => 'Dar acceso';

  @override
  String get inboxNotifRestrictedHint =>
      'Si Android dice «Ajuste restringido»: abre la información de la app, toca ⋮ y elige «Permitir ajustes restringidos». Luego vuelve y da el acceso.';

  @override
  String get inboxNotifOpenAppInfo => 'Abrir información de la app';

  @override
  String get inboxNotifApps => 'Apps que Finan escucha';

  @override
  String get inboxNotifSearch => 'Buscar app';

  @override
  String get inboxNotifNoMatch => 'Ninguna app coincide';

  @override
  String get inboxNotifOpenAndroid => 'Abrir ajustes de Android';

  @override
  String get inboxNotifTurnedOff =>
      'Apagado. Para quitar el acceso, hazlo en los ajustes de Android.';

  @override
  String inboxNotifUnreadable(String source) {
    return 'No la entendí · $source';
  }

  @override
  String get inboxNotifUnreadableNoSource => 'No la entendí';

  @override
  String get inboxNotifFillByHand => 'Llenar a mano';

  @override
  String get inboxNotifHidden => 'Texto oculto';

  @override
  String get inboxNotifFormHeader => 'Texto de la notificación';

  @override
  String get moreTitle => 'Más';

  @override
  String get moreOtherOptions => 'Otras opciones';

  @override
  String get moreOtherOptionsSubtitle => 'Categorías, recurrentes, préstamos, metas y más';

  @override
  String get moreSettings => 'Configuración';

  @override
  String get moreSettingsSubtitle => 'Cuenta, seguridad, preferencias y respaldo';

  @override
  String get categoriesTitle => 'Categorías';

  @override
  String get categoriesMoreSubtitle => 'Gastos e ingresos, con subcategorías';

  @override
  String get incomeSourcesTitle => 'Fuentes de ingreso';

  @override
  String get incomeSourcesMoreSubtitle => 'Salario, alquileres, freelance y más';

  @override
  String get preferencesTitle => 'Preferencias';

  @override
  String get preferencesMoreSubtitle => 'Moneda base y otras monedas';

  @override
  String get appearanceTitle => 'Apariencia';

  @override
  String get appearanceMoreSubtitle => 'Tema, color de la app y tarjetas de Inicio';

  @override
  String get appearanceAccent => 'Color de la app';

  @override
  String get appearanceAccentHelp =>
      'Cambia botones y selecciones. Los ingresos siguen en verde y los gastos en terracota.';

  @override
  String get appearanceHome => 'Tarjetas de Inicio';

  @override
  String get appearanceHomeHelp =>
      'Marca las que quieres ver y usa las flechas para ordenarlas. Algunas solo salen cuando tienen algo que mostrar. En pantallas anchas se reparten en dos columnas.';

  @override
  String get appearanceReset => 'Volver a lo original';

  @override
  String get homeSectionMonth => 'Resumen del mes';

  @override
  String get homeSectionByType => 'Por tipo de cuenta';

  @override
  String get homeSectionInbox => 'Pendientes de revisión';

  @override
  String get homeSectionLoanAlerts => 'Avisos de préstamos y ahorros';

  @override
  String get homeSectionLoanAlertsHidden =>
      'Las cuotas vencidas ya no saldrán en Inicio. Míralas en Préstamos.';

  @override
  String homeSectionUp(String name) {
    return 'Subir $name';
  }

  @override
  String homeSectionDown(String name) {
    return 'Bajar $name';
  }

  @override
  String get homeCustomize => 'Personalizar Inicio';

  @override
  String colorName(String token) {
    String _temp0 = intl.Intl.selectLogic(token, {
      'forest': 'Verde bosque',
      'sage': 'Salvia',
      'olive': 'Oliva',
      'mint': 'Menta',
      'teal': 'Verde azulado',
      'ocean': 'Azul océano',
      'slate': 'Azul pizarra',
      'indigo': 'Índigo',
      'lavender': 'Lavanda',
      'plum': 'Ciruela',
      'berry': 'Frambuesa',
      'rose': 'Rosa',
      'wine': 'Vino',
      'terracotta': 'Terracota',
      'orange': 'Naranja',
      'amber': 'Ámbar',
      'mustard': 'Mostaza',
      'sand': 'Arena',
      'coffee': 'Café',
      'graphite': 'Grafito',
      'other': 'Color',
    });
    return '$_temp0';
  }

  @override
  String iconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'restaurant': 'Restaurante',
      'home': 'Casa',
      'bolt': 'Electricidad',
      'car': 'Carro',
      'health': 'Salud',
      'school': 'Estudios',
      'leisure': 'Entretenimiento',
      'shopping': 'Compras',
      'bank': 'Banco',
      'more': 'Otros',
      'work': 'Trabajo',
      'store': 'Negocio',
      'trending': 'Inversión',
      'refund': 'Reembolso',
      'gift': 'Regalo',
      'pets': 'Mascotas',
      'family': 'Familia',
      'travel': 'Viajes',
      'phone': 'Teléfono',
      'sport': 'Ejercicio',
      'cafe': 'Cafetería',
      'groceries': 'Supermercado',
      'fastfood': 'Comida rápida',
      'bar': 'Bebidas',
      'fuel': 'Combustible',
      'bus': 'Transporte público',
      'taxi': 'Taxi',
      'motorcycle': 'Motor',
      'parking': 'Parqueo',
      'repair': 'Reparaciones',
      'water': 'Agua',
      'internet': 'Internet',
      'tv': 'Televisión',
      'music': 'Música',
      'games': 'Videojuegos',
      'movie': 'Cine',
      'book': 'Libros',
      'computer': 'Computadora',
      'clothes': 'Ropa',
      'beauty': 'Peluquería',
      'medicine': 'Medicinas',
      'baby': 'Bebé',
      'savings': 'Ahorro',
      'card': 'Tarjeta',
      'cash': 'Efectivo',
      'tax': 'Impuestos',
      'insurance': 'Seguro',
      'donation': 'Donaciones',
      'church': 'Iglesia',
      'beach': 'Playa',
      'hotel': 'Hotel',
      'cleaning': 'Limpieza',
      'garden': 'Jardín',
      'party': 'Fiesta',
      'other': 'Ícono',
    });
    return '$_temp0';
  }

  @override
  String get exchangeRatesTitle => 'Tasas de cambio';

  @override
  String get exchangeRatesMoreSubtitle => 'Historial y tasas actuales';

  @override
  String get backupMoreSubtitle => 'JSON, CSV y extractos bancarios';

  @override
  String get privacyModeSubtitle => 'Modo privacidad';

  @override
  String get shortcutsLabel => 'Accesos directos';

  @override
  String get shortcutInbox => 'Pendientes';

  @override
  String get bugReportTitle => 'Reportar un problema';

  @override
  String get bugReportMoreSubtitle => 'Anónimo: sin tu nombre ni tu correo';

  @override
  String get bugReportKindBug => 'Error';

  @override
  String get bugReportKindIdea => 'Idea';

  @override
  String get bugReportKindOther => 'Otro';

  @override
  String get bugReportMessageLabel => 'Qué pasó';

  @override
  String get bugReportMessageHint => 'Qué hacías, qué esperabas y qué pasó';

  @override
  String get bugReportPrivacyNote => 'No escribas montos, números de cuenta, nombres ni correos.';

  @override
  String bugReportSends(String version, String platform) {
    return 'Se envía sin tu nombre ni tu correo. Solo incluye la versión $version y la plataforma $platform.';
  }

  @override
  String get bugReportSend => 'Enviar';

  @override
  String get bugReportSent => 'Gracias. Recibimos tu reporte.';

  @override
  String get insightsTitle => 'El asistente notó';

  @override
  String get insightNoCategory => 'Sin categoría';

  @override
  String insightLargeTitle(String category) {
    return 'Gasto grande en $category';
  }

  @override
  String insightLargeSubtitle(String date, int times) {
    return '$date · unas $times veces lo normal';
  }

  @override
  String insightSpikeTitle(String category, String percent) {
    return '$category subió $percent %';
  }

  @override
  String get insightSpikeSubtitle => 'Este mes, frente a tu promedio a esta fecha';

  @override
  String insightSubscriptionTitle(String name) {
    return '$name se cobra cada mes';
  }

  @override
  String insightSubscriptionSubtitle(int months) {
    return '$months meses seguidos y no es recurrente. ¿Es una suscripción?';
  }

  @override
  String insightSmallTitle(int count, String category) {
    return '$count gastos pequeños en $category';
  }

  @override
  String get insightSmallSubtitle => 'Este mes, juntos suman';

  @override
  String get receiptScan => 'Escanear factura';

  @override
  String get receiptTakePhoto => 'Tomar foto';

  @override
  String get receiptPickImage => 'Elegir imagen';

  @override
  String get receiptReading => 'Leyendo la factura…';

  @override
  String get receiptReview => 'Revisa el monto y la fecha antes de guardar.';

  @override
  String receiptMissing(String fields) {
    return 'No encontramos: $fields.';
  }

  @override
  String get receiptFieldAmount => 'el monto';

  @override
  String get receiptFieldDate => 'la fecha';

  @override
  String get receiptFieldMerchant => 'el comercio';

  @override
  String receiptOtherCurrency(String receiptCurrency, String accountCurrency) {
    return 'El total está en $receiptCurrency y la cuenta en $accountCurrency: escribe el monto o cambia la cuenta.';
  }

  @override
  String get receiptNothing =>
      'No pudimos leer datos de la factura. Prueba con una foto más nítida o escribe el gasto.';

  @override
  String get receiptCameraFailed => 'No se pudo tomar la foto. Prueba con «Elegir imagen».';

  @override
  String get receiptReplaceTitle => '¿Reemplazar lo que escribiste?';

  @override
  String get receiptReplaceBody => 'Los datos de la factura cambiarán campos que ya llenaste.';

  @override
  String get receiptReplace => 'Reemplazar';

  @override
  String get receiptKeep => 'Dejar como está';

  @override
  String get accountLoadError => 'No se pudo cargar la cuenta';

  @override
  String get accountNotFound => 'La cuenta no existe';

  @override
  String get accountRestored => 'Cuenta restaurada';

  @override
  String get accountArchived => 'Cuenta archivada';

  @override
  String get accountDeleteTitle => '¿Eliminar cuenta?';

  @override
  String get accountDeleteBody =>
      'Solo se pueden eliminar cuentas sin movimientos. Si tiene historial, archívala.';

  @override
  String get accountDeleted => 'Cuenta eliminada';

  @override
  String get accountCardBalance => 'Saldo (negativo = deuda)';

  @override
  String get accountCurrentBalance => 'Saldo actual';

  @override
  String get accountLimit => 'Límite';

  @override
  String get accountAvailable => 'Disponible';

  @override
  String get accountStatement => 'Corte';

  @override
  String accountDay(int day) {
    return 'Día $day';
  }

  @override
  String get accountPayment => 'Pago';

  @override
  String get accountNewMovement => 'Movimiento';

  @override
  String get accountAdjustBalance => 'Ajustar saldo';

  @override
  String get transactionsLoadError => 'No se pudieron cargar los movimientos';

  @override
  String get accountNoTransactions => 'Sin movimientos en esta cuenta.';

  @override
  String get accountBalanceAdjusted => 'Saldo ajustado';

  @override
  String get accountAdjustHelp =>
      'Escribe el saldo real. Se registrará un ajuste por la diferencia; no cuenta como ingreso ni gasto.';

  @override
  String get accountRealBalance => 'Saldo real';

  @override
  String get accountAdjustConfirm => 'Ajustar';

  @override
  String get accountUpdated => 'Cuenta actualizada';

  @override
  String get accountCreated => 'Cuenta creada';

  @override
  String get accountEditTitle => 'Editar cuenta';

  @override
  String get accountNewTitle => 'Nueva cuenta';

  @override
  String get accountsSelectOne => 'Elige una cuenta para ver su detalle';

  @override
  String get accountNameHint => 'Ej. Banco Popular nómina';

  @override
  String get accountCurrencyHelp => 'Agrega más monedas en Más › Preferencias';

  @override
  String get accountCurrentDebt => 'Deuda actual';

  @override
  String get accountOpeningBalance => 'Saldo inicial';

  @override
  String get accountDebtHelp => 'Lo que debes hoy en la tarjeta';

  @override
  String get accountOpeningHelp => 'Lo que hay en la cuenta hoy';

  @override
  String get accountOpeningDate => 'Fecha del saldo inicial';

  @override
  String get accountCreditCard => 'Tarjeta de crédito';

  @override
  String get accountCreditLimit => 'Límite de crédito';

  @override
  String get accountStatementDay => 'Día de corte';

  @override
  String get accountPaymentDay => 'Día de pago';

  @override
  String get accountOptionalDetails => 'Detalles opcionales';

  @override
  String get accountInstitution => 'Institución';

  @override
  String get accountLast4 => 'Últimos 4 dígitos';

  @override
  String get accountLast4Help => 'Nunca guardes el número completo';

  @override
  String get accountIncludeInNetWorth => 'Incluir en patrimonio neto';

  @override
  String get accountMainWallet => 'Cartera principal';

  @override
  String get accountMainWalletHelp => 'Los retiros que avise tu banco entrarán aquí.';

  @override
  String get accountsLoadError => 'No se pudieron cargar las cuentas';

  @override
  String get accountsEmptyTitle => 'Aún no tienes cuentas';

  @override
  String get accountsEmptyMessage =>
      'Agrega tu efectivo, cuentas bancarias o tarjetas para empezar a registrar movimientos.';

  @override
  String get accountsEmptyAction => 'Crear primera cuenta';

  @override
  String csvColumn(int number) {
    return 'Columna $number';
  }

  @override
  String csvRateMissing(String from, String base) {
    return 'Indica la tasa $from → $base';
  }

  @override
  String csvImportResult(int imported, int duplicates, int failed) {
    return 'Importados $imported · ya existían $duplicates · con error $failed';
  }

  @override
  String get csvImportTitle => 'Importar extracto CSV';

  @override
  String get csvPickFile => 'Elegir archivo CSV';

  @override
  String get csvPickAnotherFile => 'Elegir otro archivo';

  @override
  String get csvIntro =>
      'Descarga el extracto de tu banco en CSV. El archivo se procesa solo en este dispositivo y podrás revisar cada movimiento antes de importarlo.';

  @override
  String get csvTargetAccount => 'Importar a la cuenta';

  @override
  String get csvColumns => 'Columnas';

  @override
  String get csvHasHeader => 'La primera fila es encabezado';

  @override
  String get csvDateFormat => 'Formato de fecha';

  @override
  String get csvDebit => 'Débito (gastos)';

  @override
  String get csvCredit => 'Crédito (ingresos)';

  @override
  String get csvDecimalSeparator => 'Separador decimal';

  @override
  String get csvDecimalPoint => 'Punto: 1,234.50';

  @override
  String get csvDecimalComma => 'Coma: 1.234,50';

  @override
  String get csvInvertSign => 'Invertir signo';

  @override
  String get csvInvertSignHelp => 'Actívalo si tu banco muestra los gastos en positivo';

  @override
  String get csvPreview => 'Vista previa';

  @override
  String get csvPreviewNeedsAccount => 'Elige la cuenta para ver la vista previa.';

  @override
  String csvPreviewSummary(int valid, int duplicates, int errors) {
    return '$valid para importar · $duplicates ya importados · $errors con error';
  }

  @override
  String get csvAlreadyImported => 'Ya importado';

  @override
  String csvMoreLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '…y $count líneas más',
      one: '…y 1 línea más',
    );
    return '$_temp0';
  }

  @override
  String csvImportAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importar $count movimientos',
      one: 'Importar 1 movimiento',
    );
    return '$_temp0';
  }

  @override
  String get categoryRestored => 'Categoría restaurada';

  @override
  String get categoryArchived => 'Categoría archivada';

  @override
  String get categoryAddSub => 'Agregar subcategoría';

  @override
  String get categoryNewSub => 'Nueva subcategoría';

  @override
  String get categoryNew => 'Nueva categoría';

  @override
  String get categoryEdit => 'Editar categoría';

  @override
  String get categoryIcon => 'Ícono';

  @override
  String get iconOriginal => 'Ícono original';

  @override
  String get exchangeRatesIntro =>
      'Se usan para el patrimonio neto y como sugerencia al registrar movimientos. Cambiar una tasa no modifica movimientos ya guardados.';

  @override
  String get exchangeRatesEmptyTitle => 'Sin tasas registradas';

  @override
  String get exchangeRatesEmptyMessage =>
      'Se guardan solas al registrar movimientos en otra moneda, o puedes agregarlas aquí.';

  @override
  String get exchangeRatesNew => 'Nueva tasa';

  @override
  String get exchangeRateDeleteTitle => '¿Eliminar esta tasa?';

  @override
  String exchangeRateDeleteBody(String rate, String date) {
    return '$rate, del $date. Los movimientos ya guardados no cambian.';
  }

  @override
  String get incomeSourceLoadError => 'No se pudo cargar la fuente';

  @override
  String get incomeSourceNotFound => 'La fuente no existe';

  @override
  String get incomeSourceSaved => 'Fuente guardada';

  @override
  String get incomeSourceArchived => 'Fuente archivada';

  @override
  String get incomeSourceRestored => 'Fuente restaurada';

  @override
  String get incomeSourceEdit => 'Editar fuente';

  @override
  String get incomeSourceNew => 'Nueva fuente de ingreso';

  @override
  String get incomeSourceNameHint => 'Ej. Alquiler apartamento Naco';

  @override
  String get incomeSourcePayer => 'Pagador u origen (opcional)';

  @override
  String get incomeSourcePayerHint => 'Ej. Empresa, inquilino, cliente';

  @override
  String get incomeSourceAccount => 'Cuenta donde suele entrar (opcional)';

  @override
  String get incomeSourceCategory => 'Categoría por defecto (opcional)';

  @override
  String get incomeSourceCreate => 'Crear fuente';

  @override
  String get incomeSourcesLoadError => 'No se pudieron cargar las fuentes';

  @override
  String get incomeSourcesEmptyTitle => 'Configura de dónde viene tu dinero';

  @override
  String get incomeSourcesEmptyMessage =>
      'Salario, alquiler de un apartamento, trabajos puntuales, ventas, comisiones… Cada fuente puede tener su pagador y cuenta por defecto.';

  @override
  String get incomeSourcesAdd => 'Agregar fuente';

  @override
  String get preferencesBaseCurrency => 'Moneda base';

  @override
  String get preferencesBaseCurrencyHelp => 'Los reportes se expresan en esta moneda';

  @override
  String get preferencesSecondaryCurrencies => 'Monedas secundarias';

  @override
  String get preferencesTheme => 'Tema';

  @override
  String get transactionClose => 'Cerrar';

  @override
  String get transactionDestination => 'Destino';

  @override
  String get transactionReceived => 'Recibido';

  @override
  String get transactionCounterparty => 'Contraparte';

  @override
  String get transactionMethod => 'Método';

  @override
  String transactionInBase(String base) {
    return 'En $base';
  }

  @override
  String get transactionStatus => 'Estado';

  @override
  String get transactionNote => 'Nota';

  @override
  String get filterAmountRangeInvalid => 'Revisa el rango de montos';

  @override
  String get filterAnyDate => 'Cualquier fecha';

  @override
  String get filterClear => 'Limpiar';

  @override
  String get filterClearDates => 'Quitar fechas';

  @override
  String get filterCategories => 'Categorías (incluye subcategorías)';

  @override
  String get filterMore => 'Más criterios';

  @override
  String get filterCounterparty => 'Comercio o persona contiene';

  @override
  String get filterTagsHelp => 'Separadas por coma; basta con que tenga una';

  @override
  String filterMinAmount(String currency) {
    return 'Monto mínimo ($currency)';
  }

  @override
  String filterMaxAmount(String currency) {
    return 'Monto máximo ($currency)';
  }

  @override
  String get filterApply => 'Aplicar filtros';

  @override
  String get filterRemove => 'Quitar filtro';

  @override
  String get filterRemoveAll => 'Quitar todos';

  @override
  String get transactionLoadError => 'No se pudo cargar el movimiento';

  @override
  String get transactionUpdated => 'Movimiento actualizado';

  @override
  String get transactionSaved => 'Movimiento guardado';

  @override
  String get transactionDeleteTitle => '¿Eliminar movimiento?';

  @override
  String get transactionDeleteBody => 'Podrás deshacerlo justo después.';

  @override
  String get transactionDeleted => 'Movimiento eliminado';

  @override
  String get transactionEditTitle => 'Editar movimiento';

  @override
  String get transactionBalanceAdjustment => 'Ajuste de saldo';

  @override
  String get transactionReceivedHelp => 'Lo que llega a la cuenta destino en su moneda';

  @override
  String transactionRateHelp(String from, String base) {
    return '1 $from = ? $base. Se guarda con el movimiento y no cambia después.';
  }

  @override
  String get transactionPaymentMethod => 'Método de pago (opcional)';

  @override
  String get transactionMethodUnset => 'Sin especificar';

  @override
  String get transactionTagsOptional => 'Etiquetas (opcional)';

  @override
  String get transactionTagsHint => 'Separadas por coma: viaje, trabajo';

  @override
  String get transactionNoteOptional => 'Nota (opcional)';

  @override
  String get transactionPendingTitle => 'Pendiente de confirmar';

  @override
  String get transactionPendingHelp => 'Aún no aparece en el banco';

  @override
  String get transactionIncomeSource => 'Fuente de ingreso';

  @override
  String get transactionIncomeSourceHelp => 'Crea fuentes en Más › Fuentes de ingreso';

  @override
  String get transactionPayer => 'Pagador / origen (opcional)';

  @override
  String get transactionMerchant => 'Comercio (opcional)';

  @override
  String get transactionTransfer => 'Transferencia';

  @override
  String get transactionsSearchHint => 'Buscar por descripción, cuenta, categoría o etiqueta';

  @override
  String get transactionsSearchClear => 'Limpiar búsqueda';

  @override
  String get transactionsNoAccountTitle => 'Primero crea una cuenta';

  @override
  String get transactionsNoAccountMessage =>
      'Los movimientos siempre pertenecen a una cuenta: efectivo, banco o tarjeta.';

  @override
  String transactionsLimitShown(int count) {
    return 'Se muestran los $count movimientos más recientes.';
  }

  @override
  String transactionsLimitSearched(int count) {
    return 'Se buscó en los $count movimientos más recientes.';
  }

  @override
  String get transactionsLimitMore => 'Mostrar más';

  @override
  String get transactionsLimitSearchMore => 'Buscar en los anteriores';

  @override
  String get transactionsNoResultsTitle => 'Sin resultados';

  @override
  String get transactionsNoResultsMessage => 'Prueba con otra palabra o quita algún filtro.';

  @override
  String get transactionsEmptyTitle => 'Sin movimientos todavía';

  @override
  String get transactionsEmptyMessage => 'Registra tu primer ingreso, gasto o transferencia.';

  @override
  String get transactionsMonthBalance => 'Balance del mes';

  @override
  String get transactionsCategoryOrSource => 'Categoría / fuente';

  @override
  String get sectionError => 'Algo salió mal al mostrar esta sección.';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get commonEdit => 'Editar';

  @override
  String get commonArchive => 'Archivar';

  @override
  String get commonRestore => 'Restaurar';

  @override
  String get commonOptions => 'Opciones';

  @override
  String get commonName => 'Nombre';

  @override
  String get commonType => 'Tipo';

  @override
  String get commonCurrency => 'Moneda';

  @override
  String get commonDate => 'Fecha';

  @override
  String tutorialProgress(int step, int total) {
    return 'Paso $step de $total';
  }

  @override
  String get tutorialSkip => 'Omitir';

  @override
  String get tutorialBack => 'Atrás';

  @override
  String get tutorialNext => 'Siguiente';

  @override
  String get tutorialStart => 'Empezar';

  @override
  String get tutorialDone => 'Listo';

  @override
  String get tutorialCreateAccount => 'Crear mi primera cuenta';

  @override
  String get tutorialWelcomeTitle => 'Conoce Finan en un minuto';

  @override
  String get tutorialWelcomeBody =>
      'Te enseñamos dónde está cada cosa en la app. Puedes omitirlo y verlo después en Más > Configuración.';

  @override
  String get tutorialAccountsTitle => 'Tus cuentas';

  @override
  String get tutorialAccountsBody =>
      'Aquí van tu efectivo, tus cuentas de banco, tus ahorros y tus tarjetas. Finan calcula el saldo de cada una.';

  @override
  String get tutorialTransactionsTitle => 'Tus movimientos';

  @override
  String get tutorialTransactionsBody =>
      'Todos tus gastos, ingresos y transferencias. Puedes buscarlos, filtrarlos y corregirlos.';

  @override
  String get tutorialReportsTitle => 'En qué se va el dinero';

  @override
  String get tutorialReportsBody =>
      'Mira cuánto ganas y gastas en cada periodo, y en qué categorías.';

  @override
  String get tutorialInboxTitle => 'Alertas de tu banco';

  @override
  String get tutorialInboxBody =>
      'Pega aquí la alerta que te manda el banco y Finan prepara el movimiento. Nada se guarda hasta que lo apruebes.';

  @override
  String get tutorialOptionsTitle => 'Pagos, préstamos y metas';

  @override
  String get tutorialOptionsBody =>
      'Aquí están los pagos que se repiten, los préstamos, las metas de ahorro, las categorías y las compras en línea.';

  @override
  String get tutorialSettingsTitle => 'PIN y respaldo';

  @override
  String get tutorialSettingsBody =>
      'Protege la app con un PIN y guarda un respaldo de tus datos. También puedes volver a ver este tutorial.';

  @override
  String get tutorialPrivacyTitle => 'Oculta tus montos';

  @override
  String get tutorialPrivacyBody =>
      'Toca el ojo para esconder todos los montos cuando haya alguien cerca. Tócalo otra vez para verlos.';

  @override
  String get tutorialFirstAccountTitle => 'Crea tu primera cuenta';

  @override
  String get tutorialFirstAccountBody =>
      'Empieza por tu efectivo o tu banco, con el dinero que tienes hoy. Después podrás anotar tus gastos e ingresos.';

  @override
  String get tutorialNewTitle => 'Anota un movimiento';

  @override
  String get tutorialNewBody =>
      'Toca Nuevo cada vez que gastes o recibas dinero. En un gasto puedes escanear la factura y Finan llena los datos.';

  @override
  String get tutorialReplayTitle => 'Ver el tutorial';

  @override
  String get tutorialReplaySubtitle => 'Repasa dónde está cada cosa';

  @override
  String get commonAccount => 'Cuenta';

  @override
  String get commonAmount => 'Monto';

  @override
  String get commonColor => 'Color';

  @override
  String get commonNone => 'Ninguna';

  @override
  String get commonSaveChanges => 'Guardar cambios';

  @override
  String get commonUndo => 'Deshacer';

  @override
  String get commonArchived => 'Archivada';

  @override
  String get commonShowArchived => 'Mostrar archivadas';

  @override
  String get commonHideArchived => 'Ocultar archivadas';

  @override
  String get commonDescription => 'Descripción';

  @override
  String get commonTags => 'Etiquetas';

  @override
  String get commonPending => 'Pendiente';

  @override
  String get commonRate => 'Tasa';

  @override
  String get commonFilters => 'Filtros';

  @override
  String get commonSource => 'Fuente';

  @override
  String get commonInvalidRate => 'Indica una tasa válida';

  @override
  String get commonReopenApp => 'Cierra y vuelve a abrir la app.';

  @override
  String commonRateFromTo(String from, String base) {
    return 'Tasa $from → $base';
  }
}
