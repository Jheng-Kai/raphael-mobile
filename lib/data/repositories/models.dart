part of 'phone_repository.dart';

extension ModelChoices on PhoneRepository {
  Future<void> _activeChoices() async {
    final id = choosingFor;
    if (id != null) await readChoices(id);
  }

  Json choices(int id) => profiles[id]?.object('choices') ?? {};
  Future<void> readChoices(int id) async {
    final response = await _read('members.models', {'member_id': id});
    if (response['member_id'] != id || member(id) == null) return;
    await _keepChoices(id, response);
  }

  Future<void> selectModel(int id, String ref) async {
    final options = choices(id);
    final offered = options
        .rows('sources')
        .where((s) => s['available'] == true)
        .expand((s) => s.rows('models'))
        .any((model) {
          final levels = model.rows('efforts');
          return model['available'] == true &&
              (levels.isEmpty
                  ? model['id'] == ref
                  : levels.any((e) => e['ref'] == ref));
        });
    if (!offered || ref.isEmpty) throw const LinkError('invalid');
    final reply = await _read('members.set_model', {
      'member_id': id,
      'model': ref,
    });
    if (reply['member_id'] != id || member(id) == null) {
      throw const LinkError('invalid');
    }
    await _keepChoices(id, {...options, ...reply});
  }

  Future<void> _keepChoices(int id, Json response) async {
    final value = {...?profiles[id], 'choices': response};
    profiles[id] = value;
    await _cache.put('profiles', '$id', value);
    changed();
  }
}
