import '../../data/models/wire.dart';
import '../core/screen_model.dart';

class HomeModel extends ScreenModel {
  HomeModel(super.repo);
  List<Member> get pinned => repo.members.where((m) => m.pinned).toList();
  List<Member> get members =>
      [...repo.members.where((m) => !m.pinned), ...repo.rooms]
        ..sort((a, b) => b.time.compareTo(a.time));
  bool get loading => !repo.loaded;
}
