import 'dart:async';

import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/screen_model.dart';

class ChoicesModel extends ScreenModel {
  ChoicesModel(super.repo, this.id) {
    repo.choosingFor = id;
    unawaited(perform(() => repo.readChoices(id)));
  }
  @override
  void dispose() {
    if (repo.choosingFor == id) repo.choosingFor = null;
    super.dispose();
  }

  final int id;
  Json get choices => repo.choices(id);
  String? selected;
  String? effort;
  String get current => selected ?? choices.str('model');
  Json get model =>
      choices
          .rows('sources')
          .expand((s) => s.rows('models'))
          .where((m) => m['id'] == current)
          .firstOrNull ??
      {};
  String get level =>
      effort ??
      (current == choices['model'] && choices.str('effort').isNotEmpty
          ? choices.str('effort')
          : model.str('default_effort'));
  String? get ref => model.rows('efforts').isEmpty
      ? selected
      : model
            .rows('efforts')
            .where((e) => e['id'] == level)
            .firstOrNull
            ?.str('ref');
  void choose(String name) {
    selected = name;
    effort = null;
    refresh();
  }

  void depth(String id) {
    effort = id;
    refresh();
  }

  bool get enabled => repo.online && !busy;
  bool get canSave => enabled && ref != null && ref != choices['current'];
  Future<bool> apply() => perform(() => repo.selectModel(id, ref!));
}
