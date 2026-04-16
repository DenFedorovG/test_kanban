import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/mo_indicator_row.dart';
import '../state/board_controller.dart';

class KanbanPage extends StatelessWidget {
  const KanbanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final board = context.watch<BoardController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Задачи · KPI Drive'),
        actions: [
          if (board.saving)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Обновить',
            onPressed: board.saving ? null : () => board.load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _body(context, board),
    );
  }

  Widget _body(BuildContext context, BoardController board) {
    if (board.loading && board.rows.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (board.errorMessage != null && board.rows.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 48, color: Theme.of(context).colorScheme.error),
              const SizedBox(height: 16),
              Text(
                board.errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => board.load(),
                icon: const Icon(Icons.refresh),
                label: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (board.errorMessage != null)
          MaterialBanner(
            content: Text(board.errorMessage!),
            actions: [
              TextButton(
                onPressed: board.dismissError,
                child: const Text('Скрыть'),
              ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            'Колонки: прокрутка влево-вправо колёсиком над доской, '
            'полоса прокрутки внизу, или перетаскивание мышью.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
        Expanded(
          child: board.columnIds.isEmpty
              ? const Center(child: Text('Нет колонок для отображения'))
              : _HorizontalKanbanBoard(columnIds: board.columnIds),
        ),
      ],
    );
  }
}

/// Горизонтальная доска: прокрутка мышью/тачпадом + полоса прокрутки.
class _HorizontalKanbanBoard extends StatefulWidget {
  const _HorizontalKanbanBoard({required this.columnIds});

  final List<int> columnIds;

  @override
  State<_HorizontalKanbanBoard> createState() => _HorizontalKanbanBoardState();
}

class _HorizontalKanbanBoardState extends State<_HorizontalKanbanBoard> {
  late final ScrollController _horizontal = ScrollController();

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: const _KanbanScrollBehavior(),
      child: Scrollbar(
        controller: _horizontal,
        thumbVisibility: true,
        trackVisibility: true,
        interactive: true,
        child: ListView.separated(
          controller: _horizontal,
          primary: false,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics(),
          ),
          itemCount: widget.columnIds.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, i) {
            final id = widget.columnIds[i];
            return _KanbanColumn(folderId: id);
          },
        ),
      ),
    );
  }
}

class _KanbanScrollBehavior extends MaterialScrollBehavior {
  const _KanbanScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}

class _KanbanColumn extends StatelessWidget {
  const _KanbanColumn({required this.folderId});

  final int folderId;

  @override
  Widget build(BuildContext context) {
    final board = context.watch<BoardController>();
    final tasks = board.tasksInColumn(folderId);
    final title = board.columnTitle(folderId);

    return Container(
      width: 300,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${tasks.length}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
              children: [
                _DropSlot(folderId: folderId, insertIndex: 0),
                for (var i = 0; i < tasks.length; i++) ...[
                  _DraggableTaskCard(task: tasks[i]),
                  _DropSlot(folderId: folderId, insertIndex: i + 1),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DropSlot extends StatelessWidget {
  const _DropSlot({required this.folderId, required this.insertIndex});

  final int folderId;
  final int insertIndex;

  @override
  Widget build(BuildContext context) {
    final board = context.read<BoardController>();

    return DragTarget<TaskDragData>(
      onWillAcceptWithDetails: (details) {
        if (board.saving) return false;
        return true;
      },
      onAcceptWithDetails: (details) {
        board.moveTask(details.data.indicatorToMoId, folderId, insertIndex);
      },
      builder: (context, candidate, rejected) {
        final active = candidate.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: active ? 28 : 8,
          margin: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(
            color: active
                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: active
                  ? Theme.of(context).colorScheme.primary
                  : Colors.transparent,
            ),
          ),
        );
      },
    );
  }
}

class _DraggableTaskCard extends StatelessWidget {
  const _DraggableTaskCard({required this.task});

  final MoIndicatorRow task;

  @override
  Widget build(BuildContext context) {
    final board = context.read<BoardController>();
    final data = TaskDragData(task.indicatorToMoId);
    final saving = board.saving;

    final content = _cardBody(context, task);

    // Мышь: сразу тянем за ручку. Тач: удержание на тексте.
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 10, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tooltip(
              message: 'Перенести',
              child: Draggable<TaskDragData>(
                data: data,
                maxSimultaneousDrags: saving ? 0 : 1,
                dragAnchorStrategy: pointerDragAnchorStrategy,
                feedback: _dragFeedback(context, task),
                childWhenDragging: Icon(
                  Icons.drag_indicator,
                  color: Theme.of(context).disabledColor,
                ),
                child: MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: Icon(
                    Icons.drag_indicator,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ),
            ),
            Expanded(
              child: LongPressDraggable<TaskDragData>(
                data: data,
                maxSimultaneousDrags: saving ? 0 : 1,
                dragAnchorStrategy: pointerDragAnchorStrategy,
                feedback: _dragFeedback(context, task),
                childWhenDragging: Opacity(
                  opacity: 0.35,
                  child: content,
                ),
                child: content,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardBody(BuildContext context, MoIndicatorRow task) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        task.name.isEmpty ? 'Без названия' : task.name,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }

  Widget _dragFeedback(BuildContext context, MoIndicatorRow task) {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            task.name.isEmpty ? 'Без названия' : task.name,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }
}
