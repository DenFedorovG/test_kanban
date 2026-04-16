import 'dart:io';

/// Только для VM / desktop / мобильные нативные сборки (есть `dart:io`).
String kpiBearerFromPlatformEnv() =>
    Platform.environment['KPI_BEARER_TOKEN'] ?? '';
