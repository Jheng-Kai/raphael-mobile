import 'package:flutter/widgets.dart';

import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../../data/services/profile_photo.dart';
import '../core/screen_model.dart';

class OwnerModel extends ScreenModel {
  OwnerModel(super.repo) {
    owner.addListener(_edit);
    about.addListener(_edit);
  }
  late final owner = TextEditingController(text: repo.shared.str('owner_name'));
  late final about = TextEditingController(
    text: repo.shared.str('owner_about'),
  );
  late String picture = repo.shared.str('owner_photo');
  String get name => owner.text;
  bool get editable => repo.online && !busy;
  final _changed = <String>{};
  bool _updating = false;
  bool get ready => editable && _changed.isNotEmpty;

  void _edit() {
    if (_updating) return;
    for (final entry in {
      'owner_name': owner.text,
      'owner_about': about.text,
      'owner_photo': picture,
    }.entries) {
      if (repo.shared.str(entry.key) == entry.value) {
        _changed.remove(entry.key);
      } else {
        _changed.add(entry.key);
      }
    }
    super.refresh();
  }

  @override
  void refresh() {
    _updating = true;
    if (!_changed.contains('owner_name') &&
        owner.text != repo.shared.str('owner_name')) {
      owner.text = repo.shared.str('owner_name');
    }
    if (!_changed.contains('owner_about') &&
        about.text != repo.shared.str('owner_about')) {
      about.text = repo.shared.str('owner_about');
    }
    if (!_changed.contains('owner_photo')) {
      picture = repo.shared.str('owner_photo');
    }
    _updating = false;
    super.refresh();
  }

  Future<void> photo() async {
    await perform(() async {
      final value = await profilePhoto();
      if (value != null) {
        picture = value;
        _edit();
      }
    });
  }

  void removePhoto() {
    picture = '';
    _edit();
  }

  Future<bool> save() => perform(() async {
    for (final entry in {
      'owner_name': name,
      'owner_about': about.text,
      'owner_photo': picture,
    }.entries) {
      if (_changed.contains(entry.key)) {
        await repo.setShared(entry.key, entry.value);
        _changed.remove(entry.key);
      }
    }
  });
  @override
  void dispose() {
    owner.dispose();
    about.dispose();
    super.dispose();
  }
}
