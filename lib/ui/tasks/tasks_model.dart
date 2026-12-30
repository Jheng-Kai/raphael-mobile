import 'dart:async';

import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/screen_model.dart';

class TasksModel extends ScreenModel {
  TasksModel(super.repo, {this.id, bool load = true}) {
    if (!load) return;
    if (id != null) repo.openedTask = id;
    unawaited(
      perform(() => id == null ? repo.refreshTasks() : repo.readTask(id!)),
    );
  }
  final int? id;
  Json get task => repo.task(id!);
  Json get overview => repo.overview;
  bool get enabled => repo.online && !busy;
  Future<int?> idea(Json item, String action) async {
    int? started;
    final ok = await perform(() async {
      final result = await repo.actOnTask('proactive.proposal_$action', {
        'id': item['id'],
        if (action == 'like') 'liked': item['liked'] != true,
      });
      started = result.object('task')['id'] as int?;
    });
    if (ok) haptic();
    return started;
  }

  Future<void> step(String action, [Json fields = const {}]) async {
    if (await perform(() async {
      await repo.actOnTask('proactive.$action', {'task_id': id, ...fields});
    })) {
      haptic();
    }
  }

  @override
  void dispose() {
    if (id != null && repo.openedTask == id) repo.openedTask = null;
    super.dispose();
  }
}
