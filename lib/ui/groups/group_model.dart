import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/screen_model.dart';

class GroupModel extends ScreenModel {
  GroupModel(super.repo, this.original);
  final Room? original;
  late final lead =
      repo.members.where((m) => m.data['chief'] == true).firstOrNull?.id ?? 0;
  late final selected = {lead, ...?original?.ids};
  late final request = repo.newRequest();
  String filter = '';
  late String name = original?.name ?? '';
  Room? get room => original == null ? null : repo.room(original!.id);
  List<Member> get candidates => repo.members
      .where((m) => !selected.contains(m.id) && m.named(filter.toLowerCase()))
      .toList();
  void toggle(int id) {
    if (!selected.add(id) && id != lead) selected.remove(id);
    refresh();
  }

  Future<Room?> save() async {
    Room? result;
    final ok = await perform(() async {
      result = await repo.saveRoom(
        selected.toList(),
        original: original,
        name: name,
        request: request,
      );
    });
    return ok ? result : null;
  }
}
