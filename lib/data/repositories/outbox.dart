part of 'phone_repository.dart';

const _chunk = 1024 * 1024;

String _id() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

final _storedName = RegExp(r'^[a-zA-Z0-9_-]+(?:\.[a-zA-Z0-9]+)?$');

extension Outbox on PhoneRepository {
  Future<void> draft(Thread thread, Json content) async {
    if (!paired || !available(thread)) return;
    drafts[thread.key] = content;
    await _cache.put('drafts', thread.key, content);
  }

  File _file(String id, String name, {bool download = false}) {
    if (!_storedName.hasMatch(id) ||
        name.isEmpty ||
        name == '.' ||
        name == '..' ||
        name.contains(RegExp(r'[/\\:\x00]'))) {
      throw const LinkError('invalid');
    }
    final root = download
        ? _cache.downloads.path
        : path.join(_cache.directory.path, 'files');
    return File(path.join(root, id, name));
  }

  Future<Json> stage(XFile source) async {
    final generation = _generation;
    final size = await source.length();
    final name = source.name;
    final mime =
        source.mimeType ?? lookupMimeType(name) ?? 'application/octet-stream';
    if (size == 0) throw const LinkError('empty');
    if (size > (mime.startsWith('video/') ? 1024 : 250) * _chunk) {
      throw const LinkError('oversized');
    }
    final id = _id();
    final file = _file(id, name);
    await file.parent.create(recursive: true);
    try {
      await source.openRead().cast<List<int>>().pipe(file.openWrite());
      if (generation != _generation || await file.length() != size) {
        throw const LinkError('invalid');
      }
      return {'local': id, 'name': name, 'mime': mime, 'size': size};
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    }
  }

  Future<void> discard(Json attachment) async {
    final file = _file(attachment.str('local'), attachment.str('name'));
    if (await file.exists()) await file.delete();
  }

  Future<void> send(Thread thread, Json content) async {
    final id = _id();
    final item = {...thread.params, ...content, 'request_id': id};
    if (!paired ||
        !available(thread) ||
        content.str('text').trim().isEmpty &&
            content.rows('attachments').isEmpty) {
      throw const LinkError('invalid');
    }
    if (content.str('text').runes.length > (thread.group ? 10000 : 100000) ||
        content.rows('attachments').length > 20) {
      throw const LinkError('oversized');
    }
    final generation = _generation;
    await _cache.transaction(() async {
      await _cache.put('outbox', id, item);
      await _cache.remove('drafts', thread.key);
    });
    if (generation != _generation) return;
    drafts.remove(thread.key);
    queue[id] = item;
    changed();
    _sendQueued();
  }

  Future<void> retry(String id) async {
    final generation = _generation;
    final item = queue[id];
    if (item == null || !failed.contains(id)) return;
    final updated = {...item}..remove('uploaded');
    await _cache.put('outbox', id, updated);
    if (generation != _generation || !identical(queue[id], item)) return;
    queue[id] = updated;
    failed.remove(id);
    changed();
    _sendQueued();
  }

  Future<void> _flush() async {
    final generation = _generation;
    final asked = <String>{};
    for (final id in queue.keys.toList()) {
      if (generation != _generation || !online) return;
      final item = queue[id];
      if (item == null || failed.contains(id) || !available(item.thread)) {
        continue;
      }
      try {
        if (item.containsKey('question')) {
          final chat = item.str('chat_id');
          if (chat.isNotEmpty &&
              (_answering(item.thread, chat) || !asked.add(chat))) {
            continue;
          }
          await _deliverSide(id, item);
          continue;
        }
        final files = item.rows('attachments');
        final sent = item.rows('uploaded').toList();
        for (final file in files.skip(sent.length)) {
          sent.add(await _upload(file));
          if (!queue.containsKey(id)) throw const LinkError('invalid');
          final updated = queue[id] = {...item, 'uploaded': sent};
          await _cache.put('outbox', id, updated);
        }
        final params = {...item}..remove('uploaded');
        if (files.isNotEmpty) params['attachments'] = sent;
        final group = item.thread.group;
        final result = await _read(
          group ? 'rooms.send' : 'agent_ask_text',
          params,
        );
        final turn = result.number(group ? 'message_id' : 'turn_id');
        if (turn == 0) throw const LinkError('invalid');
        var thread = item.thread;
        if (!group &&
            thread.conversation == 0 &&
            result.number('conversation_id') > 0) {
          thread = (
            member: thread.member,
            conversation: result.number('conversation_id'),
          );
          await _bindFirst(thread);
        }
        await _history(thread, turn: turn);
        if (generation != _generation) return;
        await _cache.remove('outbox', id);
        if (generation != _generation) return;
        queue.remove(id);
        changed();
        for (final file in files) {
          await discard(file);
        }
      } on LinkError catch (e) {
        if (e.transient) rethrow;
        _refused(id);
      } on FileSystemException {
        _refused(id);
      }
    }
  }

  void _refused(String id) {
    if (!queue.containsKey(id)) return;
    failed.add(id);
    changed();
  }

  Future<Json> _upload(Json file) async {
    final size = file.number('size');
    final input = _file(file.str('local'), file.str('name'));
    final info = await _read('attachments.upload', {
      'action': 'begin',
      'name': file['name'],
      'mime': file['mime'],
      'size': size,
    });
    final token = info.str('token');
    try {
      final reader = await input.open();
      try {
        var offset = 0;
        while (offset < size) {
          final bytes = await reader.read(_chunk);
          if (bytes.isEmpty) throw const LinkError('truncated');
          final result = await _read('attachments.upload', {
            'action': 'append',
            'token': token,
            'offset': offset,
            'data': base64Encode(bytes),
          });
          offset += bytes.length;
          if (offset != result['offset']) throw const LinkError('truncated');
        }
      } finally {
        await reader.close();
      }
      return await _read('attachments.upload', {
        'action': 'finish',
        'token': token,
      });
    } catch (error, stack) {
      try {
        await _read('attachments.upload', {'action': 'abort', 'token': token});
      } on LinkError {
        Error.throwWithStackTrace(error, stack);
      }
      rethrow;
    }
  }
}
