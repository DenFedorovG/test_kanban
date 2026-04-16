import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/kpi_config.dart';
import 'data/kpi_drive_client.dart';
import 'state/board_controller.dart';
import 'ui/app_theme.dart';
import 'ui/kanban_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final config = KpiConfig.resolve();
  runApp(KpiKanbanApp(config: config));
}

class KpiKanbanApp extends StatelessWidget {
  const KpiKanbanApp({super.key, required this.config});

  final KpiConfig config;

  @override
  Widget build(BuildContext context) {
    if (config.bearerToken.isEmpty) {
      return MaterialApp(
        title: 'KPI Kanban',
        theme: buildKpiTheme(),
        home: const _MissingTokenScreen(),
      );
    }

    final client = KpiDriveClient(config);

    return MultiProvider(
      providers: [
        Provider<KpiDriveClient>.value(value: client),
        ChangeNotifierProvider(
          create: (_) => BoardController(client)..load(),
        ),
      ],
      child: MaterialApp(
        title: 'KPI Kanban',
        theme: buildKpiTheme(),
        home: const KanbanPage(),
      ),
    );
  }
}

class _MissingTokenScreen extends StatelessWidget {
  const _MissingTokenScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KPI Kanban')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Нужен Bearer-токен',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 12),
            Text(
              'Запустите приложение с параметром (имя KPI_BEARER_TOKEN обязательно):\n\n'
              'flutter run '
              '--dart-define=KPI_BEARER_TOKEN=ваш_токен\n\n'
              'На Android / iOS / desktop дополнительно можно задать '
              'переменную окружения KPI_BEARER_TOKEN. В веб-сборке '
              'работает только --dart-define.',
            ),
          ],
        ),
      ),
    );
  }
}
