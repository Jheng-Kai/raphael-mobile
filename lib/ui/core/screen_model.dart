import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/repositories/phone_repository.dart';

abstract class ScreenModel extends ChangeNotifier {
  ScreenModel(this.repo) {
    repo.addListener(refresh);
  }
  final PhoneRepository repo;
  bool busy = false, failed = false, closed = false;
  Future<bool> perform(Future<void> Function() action) async {
    if (busy || !repo.online) return false;
    busy = true;
    failed = false;
    notifyListeners();
    try {
      await action();
      return true;
    } on Exception {
      failed = true;
      return false;
    } finally {
      busy = false;
      refresh();
    }
  }

  void refresh() {
    if (!closed) notifyListeners();
  }

  void haptic() {
    if (repo.options['haptics'] != false) {
      unawaited(HapticFeedback.lightImpact());
    }
  }

  @override
  void dispose() {
    closed = true;
    repo.removeListener(refresh);
    super.dispose();
  }
}
