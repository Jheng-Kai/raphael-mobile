import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/screen_model.dart';

class NewMemberModel extends ScreenModel {
  NewMemberModel(super.repo);
  int index = 0;
  bool custom = false;
  final values = <String, String>{};
  void change(String key, String value) {
    values[key] = value;
    refresh();
  }

  Future<Member?> create(Json params) async {
    Member? created;
    await perform(() async {
      created = await repo.createMember(params);
    });
    return created;
  }
}
