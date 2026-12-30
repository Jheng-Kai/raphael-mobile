import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/screen_model.dart';

class ComputerModel extends ScreenModel {
  ComputerModel(super.repo, this.thread, this.dismiss) {
    if (repo.online) {
      unawaited(_open());
    } else {
      failed = true;
    }
  }
  final Thread thread;
  final VoidCallback dismiss;
  Computer? _view;
  Timer? _retry, _renew;
  bool keyboard = false, controlKey = false;
  ui.Image? image;
  Offset? pointer;
  bool get held => _view?.held == true;
  bool get allowed => image != null && _view?.allowed == true;
  bool get ready => held && allowed && !busy && !closed;
  Size get size => Size(image!.width.toDouble(), image!.height.toDouble());

  @override
  void refresh() {
    if (closed) return;
    if (!repo.online || !repo.foreground || !repo.available(thread)) {
      unawaited(close());
      dismiss();
      return;
    }
    super.refresh();
  }

  Future<void> _open() async {
    if (closed || _view != null) return;
    final view = _view = Computer(repo, thread);
    try {
      await view.open();
      if (view != _view) return;
      _renew = Timer.periodic(Duration(milliseconds: view.renewal), (_) async {
        try {
          await view.renew();
          if (view != _view) return;
          if (!held) {
            keyboard = controlKey = false;
          }
          refresh();
        } on Exception {
          await _lost(view);
        }
      });
      while (view == _view) {
        final picture = image == null
            ? await view.next().timeout(
                Duration(milliseconds: view.renewal * 2),
              )
            : await view.next();
        if (view != _view) return;
        if (picture == null) {
          await _lost(view);
          return;
        }
        final h = picture.header, p = h.object('pointer');
        final codec = await ui.instantiateImageCodec(picture.bytes);
        final ui.Image next;
        try {
          next = (await codec.getNextFrame()).image;
        } finally {
          codec.dispose();
        }
        if (view != _view) {
          next.dispose();
          return;
        }
        if (next.width != h['width'] || next.height != h['height']) {
          next.dispose();
          throw const LinkError('invalid');
        }
        image?.dispose();
        image = next;
        if (p.isNotEmpty && !held) {
          pointer = Offset(p.number('x').toDouble(), p.number('y').toDouble());
        }
        failed = false;
        refresh();
      }
    } catch (_) {
      await _lost(view);
    }
  }

  Future<void> _reset() async {
    final view = _view;
    _view = null;
    _renew?.cancel();
    _retry?.cancel();
    keyboard = controlKey = busy = false;
    if (!closed) {
      image?.dispose();
      image = null;
    }
    pointer = null;
    await view?.close();
  }

  Future<void> _lost(Computer view) async {
    if (view != _view || closed) return;
    failed = true;
    final released = _reset();
    refresh();
    await released;
    if (!closed) _retry = Timer(const Duration(seconds: 1), _open);
  }

  Future<void> close() async {
    if (closed) return;
    closed = true;
    await _reset();
  }

  Future<void> take(bool value) async {
    final view = _view;
    if (view == null || busy || !allowed) return;
    busy = true;
    refresh();
    try {
      await view.control(value);
      if (view != _view) return;
      if (held) {
        pointer ??= size.center(Offset.zero);
      } else {
        keyboard = controlKey = false;
      }
      busy = false;
      refresh();
    } on Exception {
      await _lost(view);
    }
  }

  void send(Json event) {
    final view = _view;
    if (view == null || !ready) return;
    unawaited(view.send(event).catchError((Object _) => _lost(view)));
  }

  void move(Offset point) {
    if (!ready) return;
    pointer = Offset(
      point.dx.clamp(0.0, size.width - 1),
      point.dy.clamp(0.0, size.height - 1),
    );
    mouse('move');
    refresh();
  }

  void mouse(String kind, {String button = 'left', int dx = 0, int dy = 0}) {
    if (!ready) return;
    final pos = pointer ?? size.center(Offset.zero);
    send({
      'kind': kind,
      'x': pos.dx.round(),
      'y': pos.dy.round(),
      if (kind == 'scroll') ...{
        'dx': dx,
        'dy': dy,
      } else if (kind != 'move')
        'button': button,
    });
  }

  void key(String name) {
    void event(String key, bool pressed) =>
        send({'kind': 'key', 'key': key, 'pressed': pressed});
    if (controlKey) event('Control', true);
    event(name, true);
    event(name, false);
    if (controlKey) {
      event('Control', false);
      controlKey = false;
      refresh();
    }
  }

  void type(String text, {bool paste = false}) {
    if (!ready) return;
    if (!paste && controlKey && text.length == 1 && text.codeUnitAt(0) < 128) {
      key(text);
      return;
    }
    final points = text
        .replaceAll(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f-\x9f]'), '')
        .runes
        .toList();
    for (var i = 0; i < points.length; i += 8192) {
      send({
        'kind': paste ? 'paste' : 'text',
        'text': String.fromCharCodes(points.skip(i).take(8192)),
      });
    }
  }

  Future<void> paste() async {
    if (!ready) return;
    final view = _view;
    final value = await Clipboard.getData(Clipboard.kTextPlain);
    if (view == _view && value?.text != null) type(value!.text!, paste: true);
  }

  @override
  void dispose() {
    unawaited(close());
    image?.dispose();
    super.dispose();
  }
}
