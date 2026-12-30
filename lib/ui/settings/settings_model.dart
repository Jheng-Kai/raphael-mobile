import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/screen_model.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';

class SettingsModel extends ScreenModel {
  SettingsModel(super.repo);
  Json get shared => repo.shared;
  bool get editable => repo.online && !busy && shared.isNotEmpty;
  Future<bool> update(String key, Object value) =>
      perform(() => repo.setShared(key, value));
  String languageName(AppLocalizations w, String id) => switch (id) {
    'zh-TW' => w.zhTwSpeech,
    'zh-CN' => w.zhCnSpeech,
    'zh-HK' => w.zhHkSpeech,
    'yue-HK' => w.yueSpeech,
    _ =>
      speechCatalog
              .rows('groups')
              .expand((g) => g.rows('variants'))
              .where((v) => v['id'] == id)
              .firstOrNull
              ?.str('name') ??
          id,
  };
  String get computer => repo.computer;
  bool get connected => repo.online;
  bool get haptics => repo.options['haptics'] != false;
  String get version => repo.version;
  String selected(String key) => repo.options[key] as String? ?? 'system';
  Future<void> choose(String key, Object value) => repo.configure(key, value);
  Future<void> unpair() => repo.unpair();
}
