part of 'phone_repository.dart';

extension Tasks on PhoneRepository {
  List<Json> get jobs => [
    ...overview.rows('active'),
    ...overview.rows('ended'),
  ];
  Json task(int id) =>
      details['$id'] ?? jobs.where((j) => j['id'] == id).firstOrNull ?? {};
  Json? taskIn(Thread t) => t.member == 0 && t.conversation > 0
      ? jobs.where((j) => j['conversation_id'] == t.conversation).firstOrNull
      : null;
  bool isTask(Thread t) => taskIn(t) != null;

  Future<void> refreshTasks() async {
    final result = await _read('proactive.overview');
    final old = jobs.map((j) => j['conversation_id']).toSet();
    overview = result;
    final ids = jobs.map((j) => j['id']).toSet();
    await _cache.put('list', 'tasks', result);
    for (final id in details.keys.toList()) {
      if (!ids.contains(int.parse(id))) {
        details.remove(id);
        await _cache.remove('tasks', id);
      }
    }
    old.removeAll(jobs.map((j) => j['conversation_id']));
    if (old.isNotEmpty) {
      await _prune((t) => t.member == 0 && old.contains(t.conversation));
    }
    changed();
    final open = openedTask;
    if (open != null && ids.contains(open)) await readTask(open);
  }

  Future<void> readTask(int id) async {
    final result = await _read('proactive.task', {'task_id': id});
    await _keepTask(result.object('task'));
  }

  Future<void> _keepTask(Json task) async {
    if (task.isEmpty || !paired) return;
    final id = task.number('id').toString();
    details[id] = task;
    await _cache.put('tasks', id, task);
    changed();
  }

  Future<Json> actOnTask(String method, Json params) async {
    final reply = await _read(method, params);
    await _keepTask(reply.object('task'));
    final routine = reply.object('routine');
    if (routine.isNotEmpty) {
      _schedule(() => _profile(routine.number('member_id'), 'routines.list'));
    }
    _schedule(refreshTasks);
    return reply;
  }

  Json? questionFor(Json wait) {
    if (wait['question_id'] == null || wait['task_id'] == null) return null;
    for (final q in [current, ...waiting]) {
      if (q['id'] != wait['question_id'] ||
          q['member_id'] != wait['member_id']) {
        continue;
      }
      final card = q['permission'] == null ? q : q.object('permission');
      if ((card['task_id'] ?? q['task_id']) == wait['task_id']) return card;
    }
    return null;
  }
}
