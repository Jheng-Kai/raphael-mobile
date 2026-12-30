import 'package:flutter/services.dart';

import '../core/screen_model.dart';

class PairingModel extends ScreenModel {
  PairingModel(super.repo);
  bool get waiting => repo.pairing;
  String? get error => repo.problem;
  Future<void> scan(String code) => repo.pair(code);
  Future<void> paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    await scan(data?.text ?? '');
  }

  Future<void> cancel() => repo.unpair();
}
