import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/screen_model.dart';

class RoutineModel extends ScreenModel {
  RoutineModel(super.repo, this.member, this.original);
  final Member member;
  final Json? original;
  late String title = original?.str('title') ?? '';
  late String prompt = original?.str('prompt') ?? '';
  late Json schedule =
      original?.object('schedule') ?? {'kind': 'daily', 'time': '09:00'};
  late bool enabled = original?['enabled'] != false;
  bool get ready =>
      !busy &&
      repo.online &&
      title.trim().isNotEmpty &&
      prompt.trim().isNotEmpty;
  bool running = false;
  Future<bool> save() {
    running = false;
    return perform(
      () => repo.routine(
        member.id,
        original == null ? 'routines.create' : 'routines.update',
        {
          if (original == null)
            'member_id': member.id
          else
            'id': original!['id'],
          'title': title.trim(),
          'prompt': prompt.trim(),
          if (original == null || !identical(original!['schedule'], schedule))
            'schedule': schedule,
          'enabled': enabled,
        },
      ),
    );
  }

  Future<bool> run() {
    running = true;
    return perform(
      () => repo.routine(member.id, 'routines.run', {'id': original!['id']}),
    );
  }
}
