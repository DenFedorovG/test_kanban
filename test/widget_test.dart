import 'package:flutter_test/flutter_test.dart';

import 'package:test1/main.dart';
import 'package:test1/config/kpi_config.dart';

void main() {
  testWidgets('Экран без токена показывает подсказку', (WidgetTester tester) async {
    await tester.pumpWidget(
      const KpiKanbanApp(config: KpiConfig(bearerToken: '')),
    );

    expect(find.textContaining('Bearer'), findsWidgets);
  });
}
