part of 'phone_repository.dart';

extension Members on PhoneRepository {
  Member? member(int id) => members.where((m) => m.id == id).firstOrNull;

  Future<void> _profile(int id, String method) async {
    final reply = {
      ...await _read(method, {
        'member_id': id,
        if (method == 'members.library') 'limit': 100,
      }),
    };
    if (member(id) == null) return;
    final old = profiles[id] ?? {};
    if (method == 'members.library') {
      final files = [...reply.rows('files')];
      var page = reply;
      while (page['has_more'] == true && page.rows('files').isNotEmpty) {
        page = await _read(method, {
          'member_id': id,
          'limit': 100,
          'offset': files.length,
        });
        files.addAll(page.rows('files'));
      }
      reply['files'] = files;
      reply.remove('has_more');
      final present = files.map((f) => f['id']).toSet();
      for (final f in old.rows('files')) {
        if (!present.contains(f['id'])) await _discardLibrary(id, f);
      }
    }
    if (member(id) == null || !paired) return;
    final updated = {...?profiles[id], ...reply};
    profiles[id] = updated;
    await _cache.put('profiles', '$id', updated);
    changed();
  }

  Future<void> _discardLibrary(int id, Json f) async {
    final file = _file(
      _libraryKey(id, f.str('id')),
      f.str('name'),
      download: true,
    );
    if (await file.exists()) await file.delete();
  }

  Future<void> _trimProfiles(
    Set<int> members,
    Set<int> conversations,
    Set<int> turns,
  ) async {
    for (final id in profiles.keys.toList()) {
      final info = profiles[id]!;
      final files = info.rows('files');
      final keep = <Json>[];
      for (final f in files) {
        if (members.contains(id) ||
            conversations.contains(f['conversation_id']) ||
            turns.contains(f['turn_id'])) {
          await _discardLibrary(id, f);
        } else {
          keep.add(f);
        }
      }
      if (members.contains(id)) {
        profiles.remove(id);
        await _cache.remove('profiles', '$id');
      } else if (keep.length != files.length) {
        profiles[id] = {...info, 'files': keep};
        await _cache.put('profiles', '$id', profiles[id]!);
      }
    }
  }

  void loadProfile(int id) {
    for (final method in [
      'members.skills.list',
      'routines.list',
      'members.library',
    ]) {
      _schedule(() => _profile(id, method));
    }
  }

  Future<Member> createMember(Json params) async {
    final reply = await _read('members.create', params);
    final created = Member(reply.object('member'));
    await _members();
    return member(created.id) ?? created;
  }

  Future<void> editMember(int id, Json changes) async {
    await _read('members.update', {'id': id, ...changes});
    if (changes.containsKey('instructions')) {
      await _profile(id, 'members.skills.list');
    } else {
      await _members();
    }
  }

  Future<void> avatar(int id, XFile file) async {
    final staged = await stage(file);
    try {
      final uploaded = await _upload(staged);
      await _read('members.set_avatar', {
        'id': id,
        'stored_id': uploaded['stored_id'],
      });
      await _members();
    } finally {
      await discard(staged);
    }
  }

  Future<void> routine(int id, String method, Json params) async {
    final result = await _read(method, params);
    if (result['status'] == 'refused') throw const LinkError('refused');
    await _profile(id, 'routines.list');
  }
}

String _libraryKey(int member, String id) =>
    'library-$member-${id.replaceAll(':', '-')}';
