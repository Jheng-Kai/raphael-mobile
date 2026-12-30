import 'package:image_picker/image_picker.dart';

import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/screen_model.dart';

class ProfileModel extends ScreenModel {
  ProfileModel(super.repo, this.original, {bool side = false}) {
    if (side) {
      repo.loadSides(original.thread);
      return;
    }
    repo.loadProfile(original.id);
  }
  final Member original;
  final changes = <String, Object?>{};
  void change(String key, String value) {
    changes[key] = value;
    refresh();
  }

  Member get member => repo.member(original.id) ?? original;
  Json get info => repo.profiles[original.id] ?? {};
  Future<bool> edit(Json changes) =>
      perform(() => repo.editMember(original.id, changes));
  Future<void> photo() async {
    await perform(() async {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (file != null) await repo.avatar(original.id, file);
    });
  }
}
