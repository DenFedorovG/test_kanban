import 'platform_env_stub.dart'
    if (dart.library.io) 'platform_env_io.dart';

/// Конфигурация запросов к dev API KPI Drive.
///
/// Токен: `--dart-define=KPI_BEARER_TOKEN=...` (имя обязательно) или на
/// нативных платформах переменная окружения `KPI_BEARER_TOKEN`.
/// На Web используйте только `--dart-define`.
class KpiConfig {
  const KpiConfig({
    required this.bearerToken,
    this.baseHost = 'api.dev.kpi-drive.ru',
    this.periodStart = '2026-04-01',
    this.periodEnd = '2026-04-30',
    this.periodKey = 'month',
    this.requestedMoId = 42,
    this.authUserId = 40,
    this.behaviourKey = 'task,kpi_task',
  });

  final String bearerToken;
  final String baseHost;
  final String periodStart;
  final String periodEnd;
  final String periodKey;
  final int requestedMoId;
  final int authUserId;
  final String behaviourKey;

  Uri uri(String path) => Uri.https(baseHost, path);

  static KpiConfig resolve() {
    const fromDefine = String.fromEnvironment('KPI_BEARER_TOKEN');
    final fromEnv = kpiBearerFromPlatformEnv();
    final token = fromDefine.isNotEmpty ? fromDefine : fromEnv;
    return KpiConfig(bearerToken: token);
  }
}
