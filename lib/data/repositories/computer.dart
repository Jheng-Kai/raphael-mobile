part of 'phone_repository.dart';

extension ScreenProtection on PhoneRepository {
  Future<void> protectPicture(bool value) => _link.protectPicture(value);
}

class Computer {
  Computer(this._repo, this.thread);
  final PhoneRepository _repo;
  final Thread thread;
  final _pending = Queue<Json>();
  Json _lease = {};
  int _last = -1;
  bool _closing = false;
  Future<void>? _writing, _control;
  bool get held => _lease['held'] == true;
  bool get allowed => _lease['can_control'] == true;
  int get renewal => _lease.number('lease_ms') ~/ 2;
  Json get _target => {
    'target': _lease['target'],
    'version': _lease['version'],
  };

  Future<void> open() async {
    final reply = await _repo._read('viewer.open', thread.params);
    _lease = reply;
    if (_closing) {
      await _release();
      return;
    }
    if (reply.str('target').isEmpty ||
        reply.number('version') <= 0 ||
        renewal <= 0) {
      throw const LinkError('invalid');
    }
  }

  Future<void> renew() async {
    if (_control != null || _closing) return;
    final current = _lease;
    final reply = await _repo._read('viewer.renew', _target);
    if (_closing || !identical(current, _lease) || _control != null) return;
    if (!_matches(reply)) throw const LinkError('invalid');
    _lease = reply;
  }

  bool _matches(Json v) =>
      v['target'] == _lease['target'] && v['version'] == _lease['version'];

  Future<LiveFrame?> next() async {
    while (!_closing) {
      final image = await _repo._link.nextPicture();
      if (_closing || image == null) return null;
      final h = image.header;
      if (!_matches(h) ||
          h['kind'] != _lease['kind'] ||
          h.number('seq') <= _last) {
        continue;
      }
      if (h.number('width') <= 0 ||
          h.number('height') <= 0 ||
          image.bytes.length < 4 ||
          image.bytes[0] != 255 ||
          image.bytes[1] != 216) {
        throw const LinkError('invalid');
      }
      _last = h.number('seq');
      return image;
    }
    return null;
  }

  Future<void> control(bool value) =>
      _control ??= _setControl(value).whenComplete(() => _control = null);
  Future<void> _setControl(bool value) async {
    if (_closing || value && !allowed || value == held) return;
    await _writing;
    if (_closing) return;
    final response = await _repo._read('viewer.control', {
      ..._target,
      'held': value,
    });
    if (!_matches(response) || response['held'] != value) {
      throw const LinkError('invalid');
    }
    _lease = response;
  }

  Future<void> send(Json event) {
    if (_closing || !held || !allowed || _control != null) {
      return Future.value();
    }
    if (event['kind'] == 'move' && _pending.lastOrNull?['kind'] == 'move') {
      _pending.removeLast();
    }
    _pending.add(event);
    return _writing ??= _drain().whenComplete(() => _writing = null);
  }

  Future<void> _drain() async {
    while (_pending.isNotEmpty && !_closing && held) {
      await _repo._read('viewer.input', {
        ..._target,
        ..._pending.removeFirst(),
      });
    }
  }

  Future<void> close() async {
    if (_closing) return;
    _closing = true;
    _pending.clear();
    if (_lease.isEmpty) return;
    try {
      await _repo._link.stopPictures();
      await _writing;
      await _control;
    } on LinkError {
      return;
    } finally {
      await _release();
    }
  }

  Future<void> _release() async {
    if (_lease.isEmpty) return;
    final target = _target;
    final giveBack = held;
    _lease = {};
    for (final method in [if (giveBack) 'viewer.control', 'viewer.close']) {
      try {
        await _repo._link.request(method, {
          ...target,
          if (method == 'viewer.control') 'held': false,
        });
      } on LinkError {
        continue;
      }
    }
  }
}
