import 'package:finan_app/features/recurring/domain/outflow_heat_levels.dart';
import 'package:finan_app/features/recurring/domain/percent_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatBpPercent uses integer math and drops the sign', () {
    expect(formatBpPercent(1200), '12');
    expect(formatBpPercent(-500), '5');
    expect(formatBpPercent(1250), '12,5');
    expect(formatBpPercent(5), '0,05');
  });

  test('OutflowHeatLevels: 0 for none, quartile levels 1..4 otherwise', () {
    const values = [100, 200, 300, 400, 0, 0];
    expect(OutflowHeatLevels.levelOf(0, values), 0);
    expect(OutflowHeatLevels.levelOf(100, values), 1);
    expect(OutflowHeatLevels.levelOf(200, values), 2);
    expect(OutflowHeatLevels.levelOf(300, values), 3);
    expect(OutflowHeatLevels.levelOf(400, values), 4);
    expect(OutflowHeatLevels.levelOf(50, const []), 0);
  });
}
