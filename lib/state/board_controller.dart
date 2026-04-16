import 'package:flutter/foundation.dart';

import '../data/kpi_drive_client.dart';
import '../models/mo_indicator_row.dart';

class TaskDragData {
  const TaskDragData(this.indicatorToMoId);

  final int indicatorToMoId;
}

class BoardController extends ChangeNotifier {
  BoardController(this._api);

  final KpiDriveClient _api;

  List<MoIndicatorRow> _rows = [];
  bool loading = false;
  bool saving = false;
  String? errorMessage;

  void dismissError() {
    errorMessage = null;
    notifyListeners();
  }

  List<MoIndicatorRow> get rows => List.unmodifiable(_rows);

  /// Уникальные id колонок (папок) — все встречающиеся `parent_id`.
  List<int> get columnIds {
    final set = _rows.map((r) => r.parentId).toSet();
    final list = set.toList()..sort();
    return list;
  }

  List<MoIndicatorRow> tasksInColumn(int parentId) {
    final list = _rows.where((r) => r.parentId == parentId).toList()
      ..sort(compareTasks);
    return list;
  }

  String columnTitle(int folderId) {
    for (final r in _rows) {
      if (r.indicatorToMoId == folderId) {
        return r.name.isEmpty ? 'Колонка · $folderId' : r.name;
      }
    }
    return 'Колонка · $folderId';
  }

  Future<void> load() async {
    loading = true;
    errorMessage = null;
    notifyListeners();
    try {
      _rows = await _api.fetchMoIndicators();
      errorMessage = null;
    } on KpiApiException catch (e) {
      errorMessage = e.message;
    } catch (e) {
      errorMessage = _describeLoadFailure(e);
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Перемещение карточки в колонку [toParentId] на позицию [insertIndex] (0 — перед первой).
  Future<void> moveTask(
    int indicatorToMoId,
    int toParentId,
    int insertIndex,
  ) async {
    final index = _rows.indexWhere((r) => r.indicatorToMoId == indicatorToMoId);
    if (index < 0) return;

    final snapshot = List<MoIndicatorRow>.from(_rows);
    final moving = _rows[index];
    final oldParent = moving.parentId;

    _applyMove(
      indicatorToMoId: indicatorToMoId,
      oldParent: oldParent,
      toParent: toParentId,
      insertIndex: insertIndex,
    );
    notifyListeners();

    final updated = _rows.firstWhere((r) => r.indicatorToMoId == indicatorToMoId);
    final newOrder = updated.order;
    final parentChanged = oldParent != toParentId;

    saving = true;
    errorMessage = null;
    notifyListeners();

    try {
      if (kDebugMode) {
        debugPrint(
          '[kpi_board] drop: task=$indicatorToMoId oldParent=$oldParent '
          '→ parent=$toParentId insertIndex=$insertIndex '
          'parentChanged=$parentChanged newOrder=$newOrder '
          '(POST: ${parentChanged ? "parent_id then " : ""}order)',
        );
      }

      if (parentChanged) {
        await _api.saveIndicatorField(
          indicatorToMoId: indicatorToMoId,
          fieldName: 'parent_id',
          fieldValue: '$toParentId',
        );
      }
      await _api.saveIndicatorField(
        indicatorToMoId: indicatorToMoId,
        fieldName: 'order',
        fieldValue: '$newOrder',
      );
      await load();
    } on KpiApiException catch (e) {
      _rows = snapshot;
      errorMessage = e.message;
      notifyListeners();
    } catch (e) {
      _rows = snapshot;
      errorMessage = _describeSaveFailure(e);
      notifyListeners();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  void _applyMove({
    required int indicatorToMoId,
    required int oldParent,
    required int toParent,
    required int insertIndex,
  }) {
    final moving = _rows.firstWhere((r) => r.indicatorToMoId == indicatorToMoId);

    if (oldParent == toParent) {
      final others = _rows
          .where(
            (r) => r.parentId == oldParent && r.indicatorToMoId != indicatorToMoId,
          )
          .toList()
        ..sort(compareTasks);

      var list = [...others];
      final safeInsert = insertIndex.clamp(0, list.length);
      list.insert(safeInsert, moving);
      _renumberColumn(toParent, list);
      return;
    }

    final source = _rows
        .where(
          (r) => r.parentId == oldParent && r.indicatorToMoId != indicatorToMoId,
        )
        .toList()
      ..sort(compareTasks);

    final dest = _rows
        .where(
          (r) => r.parentId == toParent && r.indicatorToMoId != indicatorToMoId,
        )
        .toList()
      ..sort(compareTasks);

    var destList = [...dest];
    final safeInsert = insertIndex.clamp(0, destList.length);
    destList.insert(safeInsert, moving.copyWith(parentId: toParent));

    _renumberColumn(oldParent, source);
    _renumberColumn(toParent, destList);
  }

  static String _describeLoadFailure(Object error) {
    final text = error.toString();
    if (kIsWeb && _looksLikeBrowserBlockedFetch(text)) {
      return 'Не удалось загрузить задачи из браузера. Частая причина — '
          'политика CORS: сервер не разрешает запросы со страницы Flutter Web. '
          'Запустите нативно, например:\n'
          'flutter run -d linux\n'
          'или android / windows / macos.\n\n'
          'Подробности: $text';
    }
    return 'Не удалось загрузить задачи: $error';
  }

  static String _describeSaveFailure(Object error) {
    final text = error.toString();
    if (kIsWeb && _looksLikeBrowserBlockedFetch(text)) {
      return 'Сохранение из браузера недоступно (часто CORS). '
          'Используйте flutter run -d linux (или другой нативный таргет).\n\n'
          '$text';
    }
    return 'Ошибка сохранения: $error';
  }

  static bool _looksLikeBrowserBlockedFetch(String text) {
    return text.contains('Failed to fetch') ||
        text.contains('ClientException') ||
        text.contains('NetworkError');
  }

  void _renumberColumn(int parentId, List<MoIndicatorRow> ordered) {
    for (var i = 0; i < ordered.length; i++) {
      final row = ordered[i].copyWith(parentId: parentId, order: i + 1);
      final idx = _rows.indexWhere((r) => r.indicatorToMoId == row.indicatorToMoId);
      if (idx >= 0) {
        _rows[idx] = row;
      }
    }
  }
}
