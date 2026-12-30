part of 'phone_repository.dart';

extension Preferences on PhoneRepository {
  Future<void> setShared(String key, Object value) =>
      _preferences('settings.set', {'key': key, 'value': value});

  Future<void> _preferences([
    String method = 'settings.get',
    Json params = const {},
  ]) {
    final generation = _generation;
    final read = _settingsQueue.then((_) async {
      if (_generation != generation || !paired) {
        throw const LinkError('offline');
      }
      final reply = await _read(method, params);
      shared = reply.object('settings');
      computer = reply.str('computer');
      changed();
      await Future.wait([
        _cache.put('settings', 'shared', shared),
        _cache.put('settings', 'computer', {'name': computer}),
      ]);
    });
    _settingsQueue = read.catchError((Object _) {});
    return read;
  }
}
