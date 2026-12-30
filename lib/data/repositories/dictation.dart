part of 'phone_repository.dart';

class Dictation {
  Dictation(this.repo);
  static const limit = 20 * 1024 * 1024;
  final PhoneRepository repo;
  final _audio = BytesBuilder(copy: false);
  Uint8List _bytes = Uint8List(0);
  String _token = '';
  int _offset = 0, _length = 0;
  bool _resume = false, _closed = false;
  int get length => _length;
  bool get full => _length == limit;
  Future<void>? _sending;
  Object? failure;

  Future<Json> _call(String action, [Json params = const {}]) async {
    final result = await repo._read('voice.transcribe', {
      'action': action,
      if (action != 'begin') 'token': _token,
      ...params,
    });
    if (result.containsKey('reason_key')) {
      throw LinkError(result.str('reason_key'));
    }
    return result;
  }

  Future<void> begin() async {
    final result = await _call('begin', {
      'format': 'pcm_s16le',
      'sample_rate': 16000,
      'channels': 1,
    });
    _token = result.str('token');
    if (_token.isEmpty || result.number('offset') != 0) {
      throw const LinkError('invalid');
    }
    _offset = 0;
    if (_closed) await _cancelRemote();
  }

  void add(Uint8List samples) {
    final room = min(samples.length, limit - _length);
    if (_closed || room == 0) return;
    _audio.add(Uint8List.sublistView(samples, 0, room));
    _length += room;
    if (_length - _offset >= 8192) unawaited(flush());
  }

  void disconnected() {
    _resume = true;
  }

  Future<void> flush() =>
      _sending ??= _drain().whenComplete(() => _sending = null);

  Future<void> _drain() async {
    try {
      if (!repo.online || _closed) {
        _resume = true;
        return;
      }
      if (_resume) {
        _resume = false;
        final status = await _call('status');
        if (_closed) return;
        if (status['restart'] == true) {
          await begin();
        } else {
          _offset = status.number('offset');
          if (_offset.isOdd || _offset < 0 || _offset > _length) {
            throw const LinkError('invalid');
          }
        }
      }
      while (!_closed && _offset + 1 < _length) {
        if (_audio.isNotEmpty) {
          if (_bytes.length < _length) {
            final grown = Uint8List(
              max(_length, _bytes.length * 2).clamp(8192, limit),
            );
            grown.setRange(0, _bytes.length, _bytes);
            _bytes = grown;
          }
          _bytes.setRange(_length - _audio.length, _length, _audio.takeBytes());
        }
        final end = min(_length - (_length % 2), _offset + 65536);
        final result = await _call('append', {
          'offset': _offset,
          'data': base64Encode(Uint8List.sublistView(_bytes, _offset, end)),
        });
        if (_closed) return;
        final next = result.number('offset');
        if (next <= _offset || next > end || next.isOdd) {
          throw const LinkError('invalid');
        }
        _offset = next;
      }
    } on LinkError catch (e) {
      if (!e.transient) failure = e;
      _resume = true;
    } catch (e) {
      failure = e;
    }
  }

  Future<String> finish() async {
    if (_length == 0 || _length.isOdd) throw const LinkError('empty');
    await _sending;
    if (failure == null && !_closed) await flush();
    if (_resume && failure == null && !_closed) {
      throw const LinkError('offline');
    }
    if (failure != null || _closed || _offset != _length) {
      throw const LinkError('invalid');
    }
    final String text;
    try {
      text = (await _call('finish', {'size': _length})).str('text');
    } on LinkError catch (e) {
      if (e.transient) disconnected();
      rethrow;
    }
    _clear();
    return text;
  }

  void _clear() {
    _closed = true;
    _bytes = Uint8List(0);
    _audio.clear();
    _length = 0;
  }

  Future<void> _cancelRemote() async {
    if (_token.isEmpty || !repo.online) return;
    try {
      await _call('cancel');
    } on LinkError {
      return;
    }
  }

  Future<void> cancel() async {
    _clear();
    await _cancelRemote();
  }
}
