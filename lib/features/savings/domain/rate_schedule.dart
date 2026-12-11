import 'package:finan_app/features/savings/domain/savings_profile.dart';

/// An account's nominal annual rate history, looked up by local date.
final class RateSchedule {
  RateSchedule(List<SavingsRate> rates)
    : _rates = [for (final r in rates) (effectiveOn: r.effectiveOn, rateBp: r.rateBp)]
        ..sort((a, b) => a.effectiveOn.compareTo(b.effectiveOn));

  final List<({String effectiveOn, int rateBp})> _rates;

  /// Rate (bp) of the row with the latest `effectiveOn` <= [date]; 0 before
  /// the first row. Dates are `YYYY-MM-DD`, so text order is date order.
  int rateOn(String date) {
    var lo = 0;
    var hi = _rates.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_rates[mid].effectiveOn.compareTo(date) <= 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo == 0 ? 0 : _rates[lo - 1].rateBp;
  }
}
